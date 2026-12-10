local M = {}

local data_root = vim.fn.stdpath "data"
local DEFAULT_JDTLS_VERSION = "1.63.0"
local root_markers = {
  "pom.xml",
  "mvnw",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
  "gradlew",
  ".git",
}

local function jdtls_version()
  local version_file = data_root .. "/jdtls-version"
  local file = io.open(version_file, "r")
  if not file then return DEFAULT_JDTLS_VERSION end

  local version = file:read "*l"
  file:close()
  if not version or not version:match("^%d+%.%d+%.%d+$") then
    return nil, "Invalid JDTLS version in " .. version_file
  end
  return version
end

local function java_runtime()
  local java_home = vim.env.JAVA_HOME
  local java_executable
  if java_home and java_home ~= "" then
    java_home = vim.fs.normalize(java_home)
    java_executable = vim.fs.joinpath(java_home, "bin", "java")
    if vim.fn.executable(java_executable) ~= 1 then
      return nil, nil, "JAVA_HOME does not point to an executable JDK: " .. java_home
    end
  else
    java_executable = vim.fn.exepath "java"
    if java_executable == "" then return nil, nil, "Java was not found. Set JAVA_HOME or add java to PATH." end
    java_executable = vim.fn.resolve(java_executable)
    java_home = vim.fs.dirname(vim.fs.dirname(java_executable))
  end
  return java_home, java_executable
end

local function build_config(bufnr)
  local root_dir = vim.api.nvim_buf_call(bufnr, function() return vim.fs.root(0, root_markers) end)
  if not root_dir then return nil, "No Java project root found" end

  local version, version_error = jdtls_version()
  if not version then return nil, version_error end
  local jdtls_root = data_root .. "/jdtls/" .. version

  local java_home, java_executable, java_error = java_runtime()
  if not java_executable then return nil, java_error end

  local launcher = jdtls_root .. "/bin/jdtls"
  if vim.fn.executable(launcher) ~= 1 then
    return nil, "JDTLS launcher is missing or not executable: " .. launcher .. ". Run scripts/install-jdtls.sh."
  end

  local workspace_dir = data_root
    .. "/jdtls-workspaces/"
    .. version
    .. "/"
    .. vim.fn.fnamemodify(root_dir, ":t")
    .. "-"
    .. vim.fn.sha256(root_dir):sub(1, 12)

  local mason_packages = data_root .. "/mason/packages"
  local debug_root = mason_packages .. "/java-debug-adapter/extension"
  local test_root = mason_packages .. "/java-test/extension"
  local bundles = {}
  vim.list_extend(
    bundles,
    vim.split(vim.fn.glob(debug_root .. "/server/com.microsoft.java.debug.plugin-*.jar"), "\n")
  )
  local excluded_bundles = {
    "com.microsoft.java.test.runner-jar-with-dependencies.jar",
    "jacocoagent.jar",
  }
  for _, bundle in ipairs(vim.split(vim.fn.glob(test_root .. "/server/*.jar"), "\n")) do
    local filename = vim.fn.fnamemodify(bundle, ":t")
    if bundle ~= "" and not vim.tbl_contains(excluded_bundles, filename) then table.insert(bundles, bundle) end
  end
  vim.list_extend(bundles, require("spring_boot").java_extensions())

  return {
    cmd = { launcher, "--java-executable", java_executable, "-data", workspace_dir },
    root_dir = root_dir,
    settings = {
      java = {
        configuration = {
          runtimes = {
            { name = "JavaSE-25", path = java_home, default = true },
          },
        },
        completion = {
          enabled = true,
          guessMethodArguments = true,
          importSuggestions = { enabled = true },
        },
        signatureHelp = { enabled = true },
        implementationsCodeLens = { enabled = true },
        referencesCodeLens = { enabled = true },
      },
    },
    init_options = { bundles = vim.tbl_filter(function(path) return path ~= "" end, bundles) },
  }
end

function M.start(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].filetype ~= "java" then
    vim.notify("Open a Java buffer to start JDTLS.", vim.log.levels.WARN)
    return false
  end

  local config, err = build_config(bufnr)
  if not config then
    if err ~= "No Java project root found" then vim.notify(err, vim.log.levels.ERROR) end
    return false
  end

  local ok, jdtls = pcall(require, "jdtls")
  if not ok then
    vim.notify("nvim-jdtls is unavailable; check the Java plugin installation.", vim.log.levels.ERROR)
    return false
  end
  vim.api.nvim_buf_call(bufnr, function()
    jdtls.start_or_attach(config, {
      dap = {
        hotcodereplace = "auto",
        config_overrides = { console = "internalConsole" },
      },
    })
  end)
  return true
end

function M.status(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local version, version_error = jdtls_version()
  if not version then
    vim.notify(version_error, vim.log.levels.ERROR)
    return false
  end
  local clients = vim.lsp.get_clients({ bufnr = bufnr, name = "jdtls" })
  if #clients == 0 then
    vim.notify("JDTLS is not attached to this buffer.", vim.log.levels.INFO)
    return false
  end
  local client = clients[1]
  local lines = {
    "JDTLS status: attached",
    "Client ID: " .. client.id,
    "Project root: " .. (client.config.root_dir or "unknown"),
    "JDTLS version: " .. version,
    "Workspace: " .. (client.config.cmd and client.config.cmd[#client.config.cmd] or "unknown"),
  }
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
  return true
end

function M.restart(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].filetype ~= "java" then
    vim.notify("Open a Java buffer before restarting JDTLS.", vim.log.levels.WARN)
    return false
  end

  local clients = vim.lsp.get_clients({ bufnr = bufnr, name = "jdtls" })
  if #clients == 0 then return M.start(bufnr) end

  local client = clients[1]
  local attached = {}
  for attached_bufnr in pairs(client.attached_buffers or {}) do
    if vim.api.nvim_buf_is_valid(attached_bufnr) and vim.bo[attached_bufnr].filetype == "java" then
      attached[#attached + 1] = attached_bufnr
    end
  end
  if not vim.tbl_contains(attached, bufnr) then attached[#attached + 1] = bufnr end

  vim.lsp.stop_client(client.id, true)
  vim.notify("Restarting JDTLS for " .. (client.config.root_dir or "the current project") .. ".", vim.log.levels.INFO)
  vim.defer_fn(function()
    for _, attached_bufnr in ipairs(attached) do
      if vim.api.nvim_buf_is_valid(attached_bufnr) then M.start(attached_bufnr) end
    end
  end, 500)
  return true
end

return M
