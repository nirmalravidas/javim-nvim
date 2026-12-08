local data_root = vim.fn.stdpath "data"
local mason_packages = data_root .. "/mason/packages"
local jdtls_version = "1.63.0"
local jdtls_root = data_root .. "/jdtls/" .. jdtls_version
local jdtls = require "jdtls"

local root_dir = vim.fs.root(0, {
  "pom.xml",
  "mvnw",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
  "gradlew",
  ".git",
})
if not root_dir then return end

local java_home = vim.env.JAVA_HOME
local java_executable
if java_home and java_home ~= "" then
  java_home = vim.fs.normalize(java_home)
  java_executable = vim.fs.joinpath(java_home, "bin", "java")
  if vim.fn.executable(java_executable) ~= 1 then
    vim.notify("JAVA_HOME does not point to an executable JDK: " .. java_home, vim.log.levels.ERROR)
    return
  end
else
  java_executable = vim.fn.exepath "java"
  if java_executable == "" then
    vim.notify("Java was not found. Set JAVA_HOME or add java to PATH.", vim.log.levels.ERROR)
    return
  end
  java_executable = vim.fn.resolve(java_executable)
  java_home = vim.fs.dirname(vim.fs.dirname(java_executable))
end

local workspace_dir = data_root
  .. "/jdtls-workspaces/"
  .. jdtls_version
  .. "/"
  .. vim.fs.basename(root_dir)
  .. "-"
  .. vim.fn.sha256(root_dir):sub(1, 12)

local debug_root = mason_packages .. "/java-debug-adapter/extension"
local test_root = mason_packages .. "/java-test/extension"
local bundles = {}
vim.list_extend(bundles, vim.split(vim.fn.glob(debug_root .. "/server/com.microsoft.java.debug.plugin-*.jar"), "\n"))
local excluded_bundles = {
  "com.microsoft.java.test.runner-jar-with-dependencies.jar",
  "jacocoagent.jar",
}
for _, bundle in ipairs(vim.split(vim.fn.glob(test_root .. "/server/*.jar"), "\n")) do
  local filename = vim.fn.fnamemodify(bundle, ":t")
  if bundle ~= "" and not vim.tbl_contains(excluded_bundles, filename) then table.insert(bundles, bundle) end
end

local config = {
  cmd = { jdtls_root .. "/bin/jdtls", "--java-executable", java_executable, "-data", workspace_dir },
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

jdtls.start_or_attach(config, { dap = { hotcodereplace = "auto" } })
