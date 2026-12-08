local utils = require "config.java.utils"
local M = {}

local last_result

local function project_info()
  local root = utils.project_root()
  if vim.fn.filereadable(root .. "/pom.xml") == 1 then
    return root, "maven"
  end
  local gradle_markers = { "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" }
  for _, marker in ipairs(gradle_markers) do
    if vim.fn.filereadable(root .. "/" .. marker) == 1 then return root, "gradle" end
  end
  return root, nil
end

local function run_terminal(command, title)
  local ok, terminal_module = pcall(require, "toggleterm.terminal")
  if not ok then
    vim.notify("Toggleterm is not available", vim.log.levels.ERROR)
    return nil
  end
  local terminal = terminal_module.Terminal:new {
    cmd = command,
    direction = "float",
    hidden = false,
    close_on_exit = false,
  }
  terminal:toggle()
  return terminal
end

function M.run_all()
  local root, build = project_info()
  if not build then
    vim.notify("No Maven or Gradle project found", vim.log.levels.WARN)
    return
  end
  local command
  if build == "maven" then
    local executable, err = utils.find_executable(root, "mvnw", "mvn")
    if not executable then
      vim.notify(err, vim.log.levels.ERROR)
      return
    end
    command = "cd " .. vim.fn.shellescape(root) .. " && " .. vim.fn.shellescape(executable) .. " test"
  else
    local executable, err = utils.find_executable(root, "gradlew", "gradle")
    if not executable then
      vim.notify(err, vim.log.levels.ERROR)
      return
    end
    command = "cd " .. vim.fn.shellescape(root) .. " && " .. vim.fn.shellescape(executable) .. " test"
  end
  last_result = { root = root, build = build, status = "Running", command = command }
  return run_terminal(command, "Java Tests")
end

local function collect_reports(root)
  local patterns = {
    root .. "/target/surefire-reports/TEST-*.xml",
    root .. "/target/failsafe-reports/TEST-*.xml",
    root .. "/build/test-results/test/TEST-*.xml",
  }
  local reports = {}
  for _, pattern in ipairs(patterns) do
    vim.list_extend(reports, vim.fn.glob(pattern, false, true))
  end
  table.sort(reports)
  return reports
end

function M.open_results()
  local root = project_info()
  local reports = collect_reports(root)
  if #reports == 0 then
    vim.notify("No Maven/Gradle test reports found", vim.log.levels.INFO)
    return
  end

  local lines = { "Java Test Results", "Project: " .. root, "" }
  local totals = { tests = 0, failures = 0, errors = 0, skipped = 0 }
  for _, report in ipairs(reports) do
    local ok, contents = pcall(vim.fn.readfile, report)
    if ok then
      local header = table.concat(contents, "\n")
      local suite = header:match("<testsuite[^>]*")
      if suite then
        for _, key in ipairs { "tests", "failures", "errors", "skipped" } do
          local value = tonumber(suite:match(key .. '="(%d+)"'))
          if value then totals[key] = totals[key] + value end
        end
        local name = suite:match('name="([^"]*)"') or vim.fn.fnamemodify(report, ":t")
        table.insert(lines, string.format(
          "%s tests=%s failures=%s errors=%s skipped=%s",
          name,
          suite:match('tests="(%d+)"') or "?",
          suite:match('failures="(%d+)"') or "?",
          suite:match('errors="(%d+)"') or "?",
          suite:match('skipped="(%d+)"') or "?"
        ))
      end
    end
  end
  table.insert(lines, "")
  table.insert(lines, string.format(
    "Totals: tests=%d failures=%d errors=%d skipped=%d",
    totals.tests,
    totals.failures,
    totals.errors,
    totals.skipped
  ))

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false
  vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - math.min(#lines + 2, 30)) / 2)),
    col = math.max(10, math.floor((vim.o.columns - 90) / 2)),
    width = math.min(90, vim.o.columns - 4),
    height = math.min(#lines + 2, 30),
    style = "minimal",
    border = "rounded",
    title = " Java Test Results ",
    title_pos = "center",
  })
end

function M.status()
  local ok_dap, dap = pcall(require, "dap")
  local dap_status = "Inactive"
  if ok_dap then
    if dap.session and dap.session() then dap_status = "Active" end
  end
  local root, build = project_info()
  local jdtls_attached = false
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.lsp and vim.lsp.get_clients then
    jdtls_attached = #vim.lsp.get_clients({ bufnr = bufnr, name = "jdtls" }) > 0
  end
  local lines = {
    "Java Test/DAP Status",
    "Project: " .. root,
    "Build: " .. (build or "Not detected"),
    "JDTLS: " .. (jdtls_attached and "Attached" or "Not attached"),
    "DAP: " .. dap_status,
    "Test runner: " .. (build or "Not detected"),
  }
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
  return { root = root, build = build, jdtls = jdtls_attached, dap = dap_status }
end

return M
