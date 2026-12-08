local utils = require "config.java.utils"
local build_runner = require "config.java.build"
local M = {}

local function project_info(root)
  root = root or utils.project_root()
  if vim.fn.filereadable(root .. "/pom.xml") == 1 then
    return root, "maven"
  end
  local gradle_markers = { "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" }
  for _, marker in ipairs(gradle_markers) do
    if vim.fn.filereadable(root .. "/" .. marker) == 1 then return root, "gradle" end
  end
  return root, nil
end

function M.run_all(root)
  local build
  root, build = project_info(root)
  if not build then
    vim.notify("No Maven or Gradle project found", vim.log.levels.WARN)
    return
  end
  local executable, err
  if build == "maven" then
    executable, err = utils.find_executable(root, "mvnw", "mvn")
  else
    executable, err = utils.find_executable(root, "gradlew", "gradle")
  end
  if not executable then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  return build_runner.run(build == "maven" and "Maven tests" or "Gradle tests", executable, { "test" }, root)
end

function M.run_workspace()
  local root = utils.project_root()
  local service_snapshot = require("config.java.services").status_snapshot(root)
  if service_snapshot.workspace_root ~= vim.fs.normalize(root) then
    vim.notify(
      "Stop services from the previously loaded workspace and reload its manifest before testing this workspace.",
      vim.log.levels.ERROR
    )
    return
  end
  local targets = {}
  for _, service in ipairs(service_snapshot.services) do
    if service.build == "maven" or service.build == "gradle" then table.insert(targets, service) end
  end
  if #targets == 0 then
    vim.notify("No Maven/Gradle services found in the microservices workspace.", vim.log.levels.WARN)
    return
  end
  if build_runner.status_snapshot().running then
    vim.notify("A build/test command is already running.", vim.log.levels.WARN)
    return
  end

  local function run_at(index)
    local service = targets[index]
    if not service then
      vim.notify("Tests completed for all " .. #targets .. " microservice(s).", vim.log.levels.INFO)
      return
    end
    local wrapper, executable_name = service.build == "maven" and "mvnw" or "gradlew",
      service.build == "maven" and "mvn" or "gradle"
    local executable, err = utils.find_executable(service.path, wrapper, executable_name)
    if not executable then
      vim.notify("Cannot test '" .. service.name .. "': " .. err, vim.log.levels.ERROR)
      return
    end
    build_runner.run(service.build:upper() .. " tests: " .. service.name, executable, { "test" }, service.path, function(result)
      if result.error or result.code ~= 0 then
        vim.notify("Workspace test sequence stopped at '" .. service.name .. "'.", vim.log.levels.ERROR)
        return
      end
      run_at(index + 1)
    end)
  end
  run_at(1)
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

local function xml_attributes(source)
  local attributes = {}
  for key, value in source:gmatch('([%w_:%-]+)%s*=%s*"([^"]*)"') do
    attributes[key] = value
  end
  for key, value in source:gmatch("([%w_:%-]+)%s*=%s*'([^']*)'") do
    attributes[key] = value
  end
  return attributes
end

local function report_data(report)
  local ok, contents = pcall(vim.fn.readfile, report)
  if not ok then
    vim.notify("Could not read test report: " .. report, vim.log.levels.ERROR)
    return nil
  end
  contents = table.concat(contents, "\n")
  local data = { path = report, cases = {}, suite = {} }

  local suite_start, suite_name_end = contents:find("<testsuite[%s>]")
  if suite_start then
    local suite_end = contents:find(">", suite_name_end, true)
    data.suite = xml_attributes(contents:sub(suite_start + #"<testsuite", suite_end - 1))
  end

  local search_from = 1
  while true do
    local tag_start, tag_name_end = contents:find("<testcase[%s/>]", search_from)
    if not tag_start then break end
    local tag_end = contents:find(">", tag_name_end, true)
    if not tag_end then break end

    local attributes = xml_attributes(contents:sub(tag_start + #"<testcase", tag_end - 1))
    local self_closing = contents:sub(tag_start, tag_end):match("/%s*>$")
    local body = ""
    if self_closing then
      search_from = tag_end + 1
    else
      local close_start, close_end = contents:find("</testcase%s*>", tag_end + 1)
      if not close_start then
        body = contents:sub(tag_end + 1)
        search_from = #contents + 1
      else
        body = contents:sub(tag_end + 1, close_start - 1)
        search_from = close_end + 1
      end
    end

    local status = "passed"
    local detail_tag = body:match("<(failure)[%s/>]") or body:match("<(error)[%s/>]")
    if detail_tag then
      status = detail_tag
    elseif body:find("<skipped[%s/>]") then
      status = "skipped"
    end
    local detail = body:match("<failure[^>]->(.-)</failure>")
      or body:match("<error[^>]->(.-)</error>")
      or ""
    local detail_attributes = body:match("<failure([^>]*)>") or body:match("<error([^>]*)>")
    local detail_message = detail_attributes and xml_attributes(detail_attributes).message
    table.insert(data.cases, {
      class_name = attributes.classname or data.suite.name or "Unknown test class",
      name = attributes.name or "Unknown test",
      duration = tonumber(attributes.time),
      status = status,
      detail = detail_message or vim.trim(detail:gsub("<.->", " ")),
      report = report,
    })
  end
  return data
end

local function load_report_data(root)
  local reports = {}
  for _, report in ipairs(collect_reports(root)) do
    local data = report_data(report)
    if data then table.insert(reports, data) end
  end
  return reports
end

local function report_totals(reports)
  local totals = { tests = 0, failures = 0, errors = 0, skipped = 0 }
  for _, report in ipairs(reports) do
    local suite = report.suite
    for _, key in ipairs { "tests", "failures", "errors", "skipped" } do
      local count = tonumber(suite[key])
      if count then totals[key] = totals[key] + count end
    end
    if not tonumber(suite.tests) then
      for _, case in ipairs(report.cases) do
        totals.tests = totals.tests + 1
        if case.status == "failure" then totals.failures = totals.failures + 1 end
        if case.status == "error" then totals.errors = totals.errors + 1 end
        if case.status == "skipped" then totals.skipped = totals.skipped + 1 end
      end
    end
  end
  return totals
end

function M.run_case(test_case, class_only, root)
  local build
  root, build = project_info(root)
  if not build then
    vim.notify("No Maven or Gradle project found", vim.log.levels.WARN)
    return
  end
  if not test_case or not test_case.class_name or test_case.class_name == "" then
    vim.notify("The selected report entry does not identify a test class.", vim.log.levels.ERROR)
    return
  end

  local executable, err
  if build == "maven" then
    executable, err = utils.find_executable(root, "mvnw", "mvn")
  else
    executable, err = utils.find_executable(root, "gradlew", "gradle")
  end
  if not executable then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end

  local method = test_case.name
  if class_only or not method:match("^[%a_$][%w_$]*$") then method = nil end
  local args
  if build == "maven" then
    local selector = test_case.class_name .. (method and ("#" .. method) or "")
    args = { "test", "-Dtest=" .. selector }
  else
    local selector = test_case.class_name .. (method and ("." .. method) or "")
    args = { "test", "--tests", selector }
  end
  return build_runner.run(build == "maven" and "Maven test" or "Gradle test", executable, args, root)
end

function M.open_explorer()
  local root, build = project_info()
  if not build then
    vim.notify("No Maven or Gradle project found", vim.log.levels.WARN)
    return
  end
  local reports = load_report_data(root)
  if #reports == 0 then
    vim.notify("No Maven/Gradle test reports found. Run the tests first.", vim.log.levels.INFO)
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  local case_by_line = {}

  local function render()
    local totals = report_totals(reports)
    local lines = {
      "Java Test Explorer",
      "Project: " .. root .. " | Build: " .. build,
      string.format(
        "Tests: %d | Failures: %d | Errors: %d | Skipped: %d",
        totals.tests,
        totals.failures,
        totals.errors,
        totals.skipped
      ),
      "Enter: rerun test | c: rerun class | a: run all | r: refresh reports | q: close",
      "",
    }
    case_by_line = {}
    for _, report in ipairs(reports) do
      local suite_name = report.suite.name or vim.fn.fnamemodify(report.path, ":t")
      table.insert(lines, "Report: " .. suite_name)
      for _, test_case in ipairs(report.cases) do
        local row = #lines + 1
        local label = string.format("[%s] %s.%s", test_case.status:upper(), test_case.class_name, test_case.name)
        if test_case.duration then label = label .. string.format(" (%.3fs)", test_case.duration) end
        table.insert(lines, label)
        case_by_line[row] = test_case
        if test_case.detail ~= "" then table.insert(lines, "      " .. test_case.detail) end
      end
      table.insert(lines, "")
    end
    if totals.tests == 0 then table.insert(lines, "No test cases found in the reports.") end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
  end

  local width = math.min(120, math.max(30, vim.o.columns - 4))
  local height = math.min(30, math.max(8, vim.o.lines - 4))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = " Java Test Explorer ",
    title_pos = "center",
  })
  vim.wo[win].wrap = false
  render()

  local function selected_case()
    return case_by_line[vim.api.nvim_win_get_cursor(win)[1]]
  end
  vim.keymap.set("n", "<CR>", function()
    local test_case = selected_case()
    if test_case then M.run_case(test_case, false, root) end
  end, { buffer = buf, silent = true, desc = "Rerun selected test" })
  vim.keymap.set("n", "c", function()
    local test_case = selected_case()
    if test_case then M.run_case(test_case, true, root) end
  end, { buffer = buf, silent = true, desc = "Rerun selected test class" })
  vim.keymap.set("n", "a", function() M.run_all(root) end, { buffer = buf, silent = true, desc = "Run all tests" })
  vim.keymap.set("n", "r", function()
    reports = load_report_data(root)
    if #reports == 0 then
      vim.notify("No Maven/Gradle test reports found.", vim.log.levels.WARN)
      return
    end
    render()
  end, { buffer = buf, silent = true, desc = "Refresh test reports" })
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end, { buffer = buf, silent = true, desc = "Close test explorer" })
end

function M.open_results()
  local root = project_info()
  local reports = load_report_data(root)
  if #reports == 0 then
    vim.notify("No Maven/Gradle test reports found", vim.log.levels.INFO)
    return
  end

  local lines = { "Java Test Results", "Project: " .. root, "" }
  local totals = report_totals(reports)
  for _, report in ipairs(reports) do
    local suite = report.suite
    local name = suite.name or vim.fn.fnamemodify(report.path, ":t")
    table.insert(lines, string.format(
      "%s tests=%s failures=%s errors=%s skipped=%s",
      name,
      suite.tests or tostring(#report.cases),
      suite.failures or "?",
      suite.errors or "?",
      suite.skipped or "?"
    ))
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

function M.status_snapshot(root)
  local build
  root, build = project_info(root)
  local reports = build and load_report_data(root) or {}
  local totals = report_totals(reports)
  return {
    root = root,
    build = build,
    report_count = #reports,
    tests = totals.tests,
    failures = totals.failures,
    errors = totals.errors,
    skipped = totals.skipped,
  }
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
