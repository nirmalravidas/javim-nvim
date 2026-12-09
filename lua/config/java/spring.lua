local utils = require "config.java.utils"
local maven = require "config.java.maven"
local gradle = require "config.java.gradle"
local M = {}

local spring_terminal
local panel_buf
local panel_win
local source_buf
local source_win

local function build_tool(root)
  if vim.fn.filereadable(root .. "/pom.xml") == 1 then return "Maven" end

  for _, marker in ipairs { "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" } do
    if vim.fn.filereadable(root .. "/" .. marker) == 1 then return "Gradle" end
  end
end

local function active_spring_run()
  if not spring_terminal or not spring_terminal.job_id then return false end
  if vim.fn.jobwait({ spring_terminal.job_id }, 0)[1] == -1 then return true end
  spring_terminal = nil
  return false
end

local function dap_session() return require("dap").session() end

function M.run()
  local root = utils.project_root()
  local tool = build_tool(root)
  if not tool then
    vim.notify("No Maven or Gradle build found at project root: " .. root, vim.log.levels.WARN)
    return
  end
  if dap_session() then
    vim.notify("Stop the active debug session before running Spring Boot.", vim.log.levels.WARN)
    return
  end
  if active_spring_run() then
    vim.notify("Spring Boot is already running. Stop it before starting another instance.", vim.log.levels.WARN)
    return
  end

  local terminal
  if tool == "Maven" then
    terminal = maven.run "spring-boot:run"
  else
    terminal = gradle.run "bootRun"
  end
  if terminal then
    spring_terminal = terminal
    for _, mode in ipairs { "n", "t" } do
      vim.keymap.set(mode, "<C-q>", M.toggle_terminal, {
        buffer = terminal.bufnr,
        desc = "Spring Boot: hide/show run terminal",
        nowait = true,
        silent = true,
      })
    end
  end
  return terminal
end

function M.toggle_terminal()
  if not active_spring_run() then
    vim.notify("No Spring Boot run terminal is active.", vim.log.levels.INFO)
    return
  end
  spring_terminal:toggle()
end

function M.debug()
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].filetype ~= "java" then
    vim.notify("Open a Java source file before debugging Spring Boot.", vim.log.levels.WARN)
    return
  end

  local root = utils.project_root(bufnr)
  if not build_tool(root) then
    vim.notify("No Maven or Gradle build found at project root: " .. root, vim.log.levels.WARN)
    return
  end
  if active_spring_run() then
    vim.notify("Stop the running Spring Boot process before starting a debug session.", vim.log.levels.WARN)
    return
  end
  if dap_session() then
    vim.notify("A debug session is already active. Stop it before starting another.", vim.log.levels.WARN)
    return
  end
  if #vim.lsp.get_clients { bufnr = bufnr, name = "jdtls" } == 0 then
    vim.notify("JDTLS is not attached to this Java buffer.", vim.log.levels.WARN)
    return
  end

  vim.notify("Select the Spring Boot main class in the Java launch picker if prompted.", vim.log.levels.INFO)
  require("dap").continue()
end

function M.stop()
  local stopped = false
  local terminal = spring_terminal
  if active_spring_run() and terminal then
    local job_id = terminal.job_id
    vim.api.nvim_chan_send(job_id, "\003")
    vim.defer_fn(function()
      if vim.fn.jobwait({ job_id }, 0)[1] == -1 then vim.fn.jobstop(job_id) end
    end, 1500)
    stopped = true
  end

  local dap = require "dap"
  if dap.session() then
    dap.terminate()
    stopped = true
  end

  if stopped then
    vim.notify("Stop requested for the Spring Boot run/debug session.", vim.log.levels.INFO)
  else
    vim.notify("No Spring Boot run or debug session is active.", vim.log.levels.INFO)
  end
  return stopped
end

local function close_panel()
  if panel_win and vim.api.nvim_win_is_valid(panel_win) then vim.api.nvim_win_close(panel_win, true) end
  panel_win = nil
  panel_buf = nil

  if source_win and vim.api.nvim_win_is_valid(source_win) then
    vim.api.nvim_set_current_win(source_win)
    if source_buf and vim.api.nvim_buf_is_valid(source_buf) then vim.api.nvim_set_current_buf(source_buf) end
  end
end

function M.open()
  if panel_win and vim.api.nvim_win_is_valid(panel_win) then
    vim.api.nvim_set_current_win(panel_win)
    return
  end

  source_win = vim.api.nvim_get_current_win()
  source_buf = vim.api.nvim_get_current_buf()
  local root = utils.project_root(source_buf)
  local tool = build_tool(root) or "Not detected"
  local dap_active = dap_session() ~= nil
  local lines = {
    "Spring Boot Controller",
    "Project: " .. vim.fn.fnamemodify(root, ":t"),
    "Build tool: " .. tool,
    "Application: " .. (active_spring_run() and "Running" or "Stopped"),
    "Debugger: " .. (dap_active and "Active" or "Inactive"),
    "",
    "[r] Run Spring Boot",
    "[d] Debug Spring Boot",
    "[s] Stop run/debug",
    "[q] Close controller",
  }
  local width = math.min(48, math.max(1, vim.o.columns - 2))
  local height = math.min(#lines, math.max(1, vim.o.lines - 2))
  panel_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(panel_buf, 0, -1, false, lines)
  vim.bo[panel_buf].buftype = "nofile"
  vim.bo[panel_buf].bufhidden = "wipe"
  vim.bo[panel_buf].swapfile = false
  vim.bo[panel_buf].modifiable = false

  panel_win = vim.api.nvim_open_win(panel_buf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - height) / 2) - 1),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = " Spring Boot ",
    title_pos = "center",
  })
  vim.wo[panel_win].cursorline = true
  vim.wo[panel_win].number = false
  vim.wo[panel_win].relativenumber = false
  vim.wo[panel_win].signcolumn = "no"
  vim.wo[panel_win].wrap = false
  vim.api.nvim_buf_add_highlight(panel_buf, -1, "Title", 0, 0, -1)

  local function run_action(action)
    close_panel()
    action()
  end

  for key, action in pairs { r = M.run, d = M.debug, s = M.stop } do
    vim.keymap.set("n", key, function() run_action(action) end, {
      buffer = panel_buf,
      desc = "Spring Boot controller action",
      nowait = true,
      silent = true,
    })
  end
  vim.keymap.set("n", "q", close_panel, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "<Esc>", close_panel, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "<CR>", function()
    local action_by_line = { [7] = M.run, [8] = M.debug, [9] = M.stop }
    local action = action_by_line[vim.api.nvim_win_get_cursor(panel_win)[1]]
    if action then run_action(action) end
  end, { buffer = panel_buf, nowait = true, silent = true })
end

return M
