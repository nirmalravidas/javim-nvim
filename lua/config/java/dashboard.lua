local utils = require "config.java.utils"
local services = require "config.java.services"
local tests = require "config.java.tests"
local build = require "config.java.build"
local infrastructure = require "config.java.infrastructure"

local M = {}
local panel_buf
local panel_win
local panel_root

local function close()
  if panel_win and vim.api.nvim_win_is_valid(panel_win) then vim.api.nvim_win_close(panel_win, true) end
  panel_win = nil
  panel_buf = nil
end

local function dap_status()
  local ok, dap = pcall(require, "dap")
  if ok and dap.session and dap.session() then return "Active" end
  return "Inactive"
end

local function jdtls_status(root)
  if not vim.lsp or not vim.lsp.get_clients then return "Unavailable" end
  local clients = vim.lsp.get_clients({ name = "jdtls" })
  local project_root = vim.fs.normalize(root)
  for _, client in ipairs(clients) do
    local client_root = client.config and client.config.root_dir
    if client_root and vim.fs.normalize(client_root) == project_root then return "Attached" end
  end
  return "Not attached"
end

local function render()
  if not panel_buf or not vim.api.nvim_buf_is_valid(panel_buf) then return end

  local root = panel_root
  local service_snapshot = services.status_snapshot(root)
  local test_snapshot = tests.status_snapshot(root)
  local build_snapshot = build.status_snapshot()
  local infrastructure_snapshot = infrastructure.status_snapshot(root)
  local lines = {
    "Java Backend Workspace Dashboard",
    "Project: " .. root,
    string.format("JDTLS: %s | DAP: %s", jdtls_status(root), dap_status()),
    "",
    "Build and tests",
  }
  if build_snapshot.running then
    table.insert(lines, "  Build: running - " .. build_snapshot.title)
  elseif build_snapshot.last_result then
    local last = build_snapshot.last_result
    local status = last.error and ("start error: " .. last.error)
      or string.format("exit %s, %d diagnostics", tostring(last.code), last.diagnostics or 0)
    table.insert(lines, "  Last build: " .. last.title .. " (" .. status .. ")")
  else
    table.insert(lines, "  Build: no recent run")
  end
  if test_snapshot.build then
    table.insert(lines, string.format(
      "  Tests: %d total, %d failures, %d errors, %d skipped (%d report files)",
      test_snapshot.tests,
      test_snapshot.failures,
      test_snapshot.errors,
      test_snapshot.skipped,
      test_snapshot.report_count
    ))
  else
    table.insert(lines, "  Tests: no Maven/Gradle project detected")
  end

  table.insert(lines, "")
  table.insert(lines, "Microservices")
  if service_snapshot.workspace_root and service_snapshot.workspace_root ~= root then
    table.insert(lines, "  Loaded workspace: " .. service_snapshot.workspace_root)
  end
  if #service_snapshot.services == 0 then
    table.insert(lines, "  No services registered")
  else
    for _, service in ipairs(service_snapshot.services) do
      local details = service.status
      if service.role ~= "service" then details = details .. " | role " .. service.role end
      if service.port then
        details = details .. " | port " .. service.port
      elseif service.port_configured then
        details = details .. " | invalid port configuration"
      end
      if #service.depends_on > 0 then details = details .. " | depends on " .. table.concat(service.depends_on, ", ") end
      if type(service.external_dependencies) == "table" and #service.external_dependencies > 0 then
        local names = {}
        for _, dependency in ipairs(service.external_dependencies) do
          table.insert(names, type(dependency) == "table" and (dependency.name or "external") or tostring(dependency))
        end
        details = details .. " | external: " .. table.concat(names, ", ")
      end
      if service.discovery then
        local discovery = type(service.discovery) == "table"
            and (service.discovery.provider or service.discovery.type or "configured")
          or tostring(service.discovery)
        details = details .. " | discovery " .. tostring(discovery)
      end
      table.insert(lines, string.format("  - %s: %s", service.name, details))
      if #service.history > 0 then
        local recent = {}
        for index = math.max(1, #service.history - 2), #service.history do
          local event = service.history[index]
          table.insert(recent, event.status .. "@" .. os.date("%H:%M:%S", event.timestamp))
        end
        table.insert(lines, "      Health history: " .. table.concat(recent, " -> "))
      end
    end
    table.insert(lines, "  Dependency/communication graph")
    for _, service in ipairs(service_snapshot.services) do
      local edges = {}
      for _, dependency in ipairs(service.depends_on) do
        table.insert(edges, "dependsOn:" .. dependency)
      end
      for _, target in ipairs(service.calls_services) do
        table.insert(edges, "calls:" .. tostring(target))
      end
      if type(service.external_dependencies) == "table" then
        for _, dependency in ipairs(service.external_dependencies) do
          local name = type(dependency) == "table" and dependency.name or dependency
          table.insert(edges, "external:" .. tostring(name or "dependency"))
        end
      end
      table.insert(lines, "    " .. service.name .. " -> " .. (#edges > 0 and table.concat(edges, ", ") or "(no declared edges)"))
    end
  end

  table.insert(lines, "")
  table.insert(lines, "Docker Compose")
  table.insert(lines, "  Docker: " .. (infrastructure_snapshot.docker_available and "available" or "not available"))
  table.insert(lines, "  Compose: " .. (infrastructure_snapshot.compose_available and "available" or "not available"))
  if infrastructure_snapshot.error then
    table.insert(lines, "  Status query: " .. infrastructure_snapshot.error)
  elseif #infrastructure_snapshot.containers == 0 then
    table.insert(lines, "  No running containers reported")
  else
    for _, container in ipairs(infrastructure_snapshot.containers) do
      local health = container.health ~= "" and (" (" .. container.health .. ")") or ""
      table.insert(lines, string.format(
        "  - %s: %s%s",
        container.service or container.name,
        container.state,
        health
      ))
    end
  end

  table.insert(lines, "")
  table.insert(lines, "Keys: r refresh | m services | t tests | c compose status | b build output | q close")
  vim.bo[panel_buf].modifiable = true
  vim.api.nvim_buf_set_lines(panel_buf, 0, -1, false, lines)
  vim.bo[panel_buf].modifiable = false
end

function M.open()
  if panel_win and vim.api.nvim_win_is_valid(panel_win) then
    vim.api.nvim_set_current_win(panel_win)
    render()
    return
  end

  panel_root = utils.project_root(vim.api.nvim_get_current_buf())
  panel_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[panel_buf].buftype = "nofile"
  vim.bo[panel_buf].bufhidden = "wipe"
  vim.bo[panel_buf].swapfile = false
  local width = math.min(110, math.max(40, vim.o.columns - 4))
  local height = math.min(32, math.max(8, vim.o.lines - 4))
  panel_win = vim.api.nvim_open_win(panel_buf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = " Java IDE Dashboard ",
    title_pos = "center",
  })
  vim.wo[panel_win].wrap = false
  vim.keymap.set("n", "r", render, { buffer = panel_buf, silent = true, desc = "Refresh Java dashboard" })
  vim.keymap.set("n", "m", function()
    close()
    services.open()
  end, { buffer = panel_buf, silent = true, desc = "Open microservices controller" })
  vim.keymap.set("n", "t", function()
    close()
    tests.open_explorer()
  end, { buffer = panel_buf, silent = true, desc = "Open Java test explorer" })
  vim.keymap.set("n", "c", function()
    close()
    infrastructure.compose_ps()
  end, { buffer = panel_buf, silent = true, desc = "Show Compose status" })
  vim.keymap.set("n", "b", function()
    close()
    build.open_last()
  end, { buffer = panel_buf, silent = true, desc = "Open latest build output" })
  vim.keymap.set("n", "q", close, { buffer = panel_buf, silent = true, desc = "Close Java dashboard" })
  vim.keymap.set("n", "<Esc>", close, { buffer = panel_buf, silent = true, desc = "Close Java dashboard" })
  render()
end

return M
