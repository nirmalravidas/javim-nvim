local utils = require "config.java.utils"
local M = {}

local function compose_file(root)
  root = root or utils.project_root()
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

local function decode_compose_entries(output)
  local entries = {}
  local ok, decoded = pcall(vim.json.decode, output)
  if ok and type(decoded) == "table" then
    if decoded[1] then
      entries = decoded
    elseif decoded.Service or decoded.Name then
      entries = { decoded }
    end
    return entries
  end
  for line in output:gmatch("[^\r\n]+") do
    local line_ok, entry = pcall(vim.json.decode, line)
    if line_ok and type(entry) == "table" then table.insert(entries, entry) end
  end
  return entries
end

local function compose_status(root, file, prefix)
  if not file or not prefix then
    return {
      available = prefix ~= nil,
      containers = {},
    }
  end

  local command = prefix == "docker compose" and { "docker", "compose" } or { "docker-compose" }
  vim.list_extend(command, { "-f", file, "ps", "--format", "json" })
  local ok, process = pcall(vim.system, command, { cwd = root, text = true })
  if not ok then return { available = true, containers = {}, error = tostring(process) } end

  local result = process:wait(2000)
  if not result then
    process:kill(15)
    result = process:wait(500)
    if not result then
      process:kill(9)
      process:wait(500)
    end
    return { available = true, containers = {}, error = "Compose status query timed out." }
  end
  if result.code ~= 0 then
    return {
      available = true,
      containers = {},
      error = vim.trim(result.stderr or result.stdout or "Compose status query failed."),
    }
  end

  local containers = {}
  for _, entry in ipairs(decode_compose_entries(result.stdout or "")) do
    table.insert(containers, {
      name = entry.Name or entry.name or entry.Service or entry.service or "Unknown",
      service = entry.Service or entry.service,
      state = entry.State or entry.state or entry.Status or entry.status or "Unknown",
      health = entry.Health or entry.health or "",
    })
  end
  return { available = true, containers = containers }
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

function M.status_snapshot(root)
  local root, file = compose_file(root)
  local docker = docker_available()
  local prefix = compose_prefix(root)
  local compose = prefix ~= nil
  local snapshot = {
    root = root,
    file = file,
    docker_available = docker,
    compose_available = compose,
    containers = {},
  }
  if file and compose then
    local status = compose_status(root, file, prefix)
    snapshot.containers = status.containers
    snapshot.error = status.error
  end
  return snapshot
end

function M.status()
  local snapshot = M.status_snapshot()
  local root, file = snapshot.root, snapshot.file
  local lines = {
    "Docker Infrastructure Status",
    "Project: " .. root,
    "Docker: " .. (snapshot.docker_available and "Available" or "Not available"),
    "Compose file: " .. (file or "Not found"),
  }
  if file then
    table.insert(lines, "Compose: " .. (snapshot.compose_available and "Available" or "Not available"))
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
  if snapshot.error then table.insert(lines, "Container status: " .. snapshot.error) end
  for _, container in ipairs(snapshot.containers) do
    local health = container.health ~= "" and (" (" .. container.health .. ")") or ""
    table.insert(lines, string.format("%s: %s%s", container.service or container.name, container.state, health))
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
