local utils = require "config.java.utils"
local M = {}

local function compose_file()
  local root = utils.project_root()
  local candidates = {
    "compose.yaml",
    "compose.yml",
    "docker-compose.yaml",
    "docker-compose.yml",
  }
  for _, name in ipairs(candidates) do
    local path = root .. "/" .. name
    if vim.fn.filereadable(path) == 1 then return root, path end
  end
  return root, nil
end

local function docker_available()
  return vim.fn.executable("docker") == 1
end

local function compose_prefix(root)
  if not docker_available() then return nil end
  local compose_check = vim.system
    and vim.system({ "docker", "compose", "version" }, { text = true }):wait()
  if compose_check and compose_check.code == 0 then
    return "docker compose"
  end
  if vim.fn.executable("docker-compose") == 1 then
    return "docker-compose"
  end
  return nil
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

local function compose_command(action)
  local root, file = compose_file()
  if not file then
    vim.notify("No Docker Compose file found", vim.log.levels.WARN)
    return nil
  end
  local compose = compose_prefix(root)
  if not compose then
    vim.notify("Docker Compose is not available", vim.log.levels.ERROR)
    return nil
  end
  return "cd " .. vim.fn.shellescape(root) .. " && " .. compose
    .. " -f " .. vim.fn.shellescape(file)
    .. " " .. action
end

function M.status()
  local root, file = compose_file()
  local lines = {
    "Docker Infrastructure Status",
    "Project: " .. root,
    "Docker: " .. (docker_available() and "Available" or "Not available"),
    "Compose file: " .. (file or "Not found"),
  }
  if file then
    table.insert(lines, "Compose: " .. (compose_prefix(root) and "Available" or "Not available"))
    local ok, contents = pcall(vim.fn.readfile, file)
    if ok then
      local text = table.concat(contents, "\n"):lower()
      local infrastructure = {}
      for _, item in ipairs {
        { "postgresql", "postgres" },
        { "mysql", "mysql" },
        { "mongodb", "mongo" },
        { "redis", "redis" },
        { "kafka", "kafka" },
        { "rabbitmq", "rabbitmq" },
      } do
        if text:find(item[2], 1, true) then table.insert(infrastructure, item[1]) end
      end
      if #infrastructure > 0 then
        table.insert(lines, "Detected infrastructure: " .. table.concat(infrastructure, ", "))
      end
    end
  end
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO)
end

function M.compose_up()
  local command = compose_command("up -d")
  if command then return run_terminal(command, "Docker Compose Up") end
end

function M.compose_down()
  local command = compose_command("down")
  if command then return run_terminal(command, "Docker Compose Down") end
end

function M.compose_restart()
  local command = compose_command("restart")
  if command then return run_terminal(command, "Docker Compose Restart") end
end

function M.compose_ps()
  local command = compose_command("ps")
  if command then return run_terminal(command, "Docker Compose Status") end
end

function M.compose_logs()
  local command = compose_command("logs --tail=500 --follow")
  if command then return run_terminal(command, "Docker Compose Logs") end
end

function M.compose_pull()
  local command = compose_command("pull")
  if command then return run_terminal(command, "Docker Compose Pull") end
end

return M
