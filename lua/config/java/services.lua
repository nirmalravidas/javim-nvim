local utils = require "config.java.utils"
local M = {}

local workspace_root
local manifest_path
local services = {}
local process_by_name = {}
local health_by_name = {}
local profile_by_name = {}
local log_by_name = {}

local panel_buf
local panel_win
local source_win
local source_buf

local function normalized_root(path)
  if path == "" then return vim.fn.getcwd() end
  return vim.fs.normalize(path)
end

local function find_manifest(root)
  local candidates = {
    root .. "/.java-ide/microservices.json",
    root .. "/microservices.json",
  }
  for _, candidate in ipairs(candidates) do
    if vim.fn.filereadable(candidate) == 1 then return candidate end
  end
  return nil
end

local function build_tool(root)
  if vim.fn.filereadable(root .. "/pom.xml") == 1 then return "maven" end
  for _, marker in ipairs {
    "build.gradle",
    "build.gradle.kts",
    "settings.gradle",
    "settings.gradle.kts",
  } do
    if vim.fn.filereadable(root .. "/" .. marker) == 1 then return "gradle" end
  end
  return nil
end

local function has_spring_dependencies(root)
  local files = { "pom.xml", "build.gradle", "build.gradle.kts" }
  for _, filename in ipairs(files) do
    local path = root .. "/" .. filename
    if vim.fn.filereadable(path) == 1 then
      local ok, contents = pcall(vim.fn.readfile, path)
      if ok then
        local text = table.concat(contents, "\n"):lower()
        if text:find("spring%-boot", 1, false)
          or text:find("org.springframework.boot", 1, false) then
          return true
        end
      end
    end
  end
  return false
end

local function discover_services(root)
  local discovered = {}
  local entries = vim.fn.glob(root .. "/*", false, true)
  table.sort(entries)
  for _, path in ipairs(entries) do
    if vim.fn.isdirectory(path) == 1 then
      local tool = build_tool(path)
      if tool and has_spring_dependencies(path) then
        table.insert(discovered, {
          name = vim.fs.basename(path),
          path = path,
          build = tool,
        })
      end
    end
  end
  return discovered
end

local function resolve_service(service)
  local name = tostring(service.name or "")
  local path = service.path
  if not path or path == "" then path = name end
  if not path:match("^/") then
    path = workspace_root .. "/" .. path
  end
  path = vim.fs.normalize(path)
  return {
    name = name,
    path = path,
    build = service.build or build_tool(path),
    command = service.command,
    health_url = service.healthUrl or service.health_url,
    env = service.env or {},
    profiles = service.profiles or {},
    jvm_args = service.jvmArgs or service.jvm_args or {},
    log_file = service.logFile or service.log_file,
    depends_on = service.dependsOn or service.depends_on or {},
  }
end

local function load_manifest()
  workspace_root = normalized_root(utils.project_root())
  manifest_path = find_manifest(workspace_root)
  services = {}

  if manifest_path then
    local ok, contents = pcall(vim.fn.readfile, manifest_path)
    if not ok then
      vim.notify("Could not read microservices manifest: " .. manifest_path, vim.log.levels.ERROR)
      return
    end
    local decoded_ok, manifest = pcall(vim.json.decode, table.concat(contents, "\n"))
    if not decoded_ok or type(manifest) ~= "table" or type(manifest.services) ~= "table" then
      vim.notify("Invalid microservices manifest: " .. manifest_path, vim.log.levels.ERROR)
      return
    end
    if manifest.root and manifest.root ~= "" then
      workspace_root = manifest.root:match("^/")
        and vim.fs.normalize(manifest.root)
        or vim.fs.normalize(workspace_root .. "/" .. manifest.root)
    end
    for _, service in ipairs(manifest.services) do
      local resolved = resolve_service(service)
      if resolved.name ~= "" then table.insert(services, resolved) end
    end
  else
    services = discover_services(workspace_root)
  end

  local seen = {}
  local unique = {}
  for _, service in ipairs(services) do
    if not seen[service.name] then
      seen[service.name] = true
      table.insert(unique, service)
    end
  end
  services = unique
end

local function active_process(name)
  local terminal = process_by_name[name]
  if not terminal or not terminal.job_id then return false end
  local status = vim.fn.jobwait({ terminal.job_id }, 0)[1]
  if status ~= -1 then
    process_by_name[name] = nil
    health_by_name[name] = "Stopped"
    return false
  end
  return true
end

local function find_service(name)
  if not name or name == "" then
    if #services == 1 then return services[1] end
    return nil
  end
  for _, service in ipairs(services) do
    if service.name == name then return service end
  end
  return nil
end

local function environment_prefix(env)
  local parts = {}
  for key, value in pairs(env) do
    if tostring(key):match("^[_A-Za-z][_A-Za-z0-9]*$") then
      table.insert(parts, tostring(key) .. "=" .. vim.fn.shellescape(tostring(value)))
    end
  end
  table.sort(parts)
  if #parts == 0 then return "" end
  return "env " .. table.concat(parts, " ") .. " "
end

local function default_command(service)
  if service.build == "maven" then
    local executable, err = utils.find_executable(service.path, "mvnw", "mvn")
    if not executable then return nil, err end
    return vim.fn.shellescape(executable) .. " spring-boot:run"
  end
  if service.build == "gradle" then
    local executable, err = utils.find_executable(service.path, "gradlew", "gradle")
    if not executable then return nil, err end
    return vim.fn.shellescape(executable) .. " bootRun"
  end
  return nil, "No Maven or Gradle build detected for service '" .. service.name .. "'."
end

function M.reload()
  for name, terminal in pairs(process_by_name) do
    if terminal and terminal.job_id then
      vim.notify("Stop running microservice '" .. name .. "' before reloading the workspace.", vim.log.levels.WARN)
      return false
    end
  end
  load_manifest()
  health_by_name = {}
  vim.notify(
    (#services > 0 and ("Loaded " .. #services .. " microservice(s).") or "No microservices detected."),
    vim.log.levels.INFO
  )
  return true
end

function M.start(name)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    return nil
  end
  if active_process(service.name) then
    vim.notify("Microservice '" .. service.name .. "' is already running.", vim.log.levels.INFO)
    return process_by_name[service.name]
  end
  if vim.fn.isdirectory(service.path) ~= 1 then
    vim.notify("Microservice path does not exist: " .. service.path, vim.log.levels.ERROR)
    return nil
  end

  local command, command_error
  if service.command and service.command ~= "" then
    command = service.command
  else
    command, command_error = default_command(service)
  end
  if not command or command == "" then
    vim.notify(command_error or ("Could not determine a build command for '" .. service.name .. "'"), vim.log.levels.ERROR)
    return nil
  end
  local ok, terminal_module = pcall(require, "toggleterm.terminal")
  if not ok then
    vim.notify("Toggleterm is not available", vim.log.levels.ERROR)
    return nil
  end

  local env = vim.deepcopy(service.env)
  local profile = profile_by_name[service.name]
  if not profile and type(service.profiles) == "table" and #service.profiles > 0 then
    profile = service.profiles[1]
  end
  if profile and profile ~= "" then env.SPRING_PROFILES_ACTIVE = profile end
  if type(service.jvm_args) == "table" and #service.jvm_args > 0 then
    env.JAVA_TOOL_OPTIONS = table.concat(service.jvm_args, " ")
  end

  local full_command = "cd " .. vim.fn.shellescape(service.path) .. " && "
    .. environment_prefix(env)
    .. command
  local log_file = service.log_file
  if not log_file or log_file == "" then
    local log_dir = vim.fn.stdpath("state") .. "/java-development-nvim/services"
    vim.fn.mkdir(log_dir, "p")
    log_file = log_dir .. "/" .. service.name:gsub("[^%w_.-]", "_") .. ".log"
  elseif not log_file:match("^/") then
    log_file = service.path .. "/" .. log_file
  end
  log_by_name[service.name] = vim.fs.normalize(log_file)
  local log_directory = vim.fs.dirname(log_by_name[service.name])
  if vim.fn.mkdir(log_directory, "p") == 0 and vim.fn.isdirectory(log_directory) ~= 1 then
    vim.notify("Could not create service log directory: " .. log_directory, vim.log.levels.ERROR)
    return nil
  end
  full_command = "set -o pipefail 2>/dev/null; " .. full_command
    .. " 2>&1 | tee -a " .. vim.fn.shellescape(log_by_name[service.name])
  local terminal = terminal_module.Terminal:new {
    cmd = full_command,
    direction = "float",
    hidden = true,
    close_on_exit = false,
  }
  terminal:toggle()
  process_by_name[service.name] = terminal
  health_by_name[service.name] = "Starting"

  local name_buffer = terminal.bufnr
  for _, mode in ipairs { "n", "t" } do
    vim.keymap.set(mode, "<C-q>", function() M.toggle_terminal(service.name) end, {
      buffer = name_buffer,
      desc = "Microservice: hide/show terminal",
      nowait = true,
      silent = true,
    })
  end
  M.refresh_health(service)
  return terminal
end

function M.stop(name)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if service then
    local terminal = process_by_name[service.name]
    if not terminal or not terminal.job_id then
      vim.notify("Microservice '" .. service.name .. "' is not running.", vim.log.levels.INFO)
      return false
    end

    vim.api.nvim_chan_send(terminal.job_id, "\003")
    vim.defer_fn(function()
      if vim.fn.jobwait({ terminal.job_id }, 0)[1] == -1 then vim.fn.jobstop(terminal.job_id) end
      process_by_name[service.name] = nil
      health_by_name[service.name] = "Stopped"
    end, 1500)
    return true
  end

  if not name or name == "" then
    vim.notify("Select a service name.", vim.log.levels.WARN)
  else
    vim.notify("Unknown microservice: " .. name, vim.log.levels.WARN)
  end
  return false
end

function M.restart(name)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    return nil
  end
  if not active_process(service.name) then return M.start(service.name) end

  M.stop(service.name)
  vim.defer_fn(function()
    local terminal = process_by_name[service.name]
    if terminal and terminal.job_id then vim.fn.jobstop(terminal.job_id) end
    process_by_name[service.name] = nil
    health_by_name[service.name] = "Stopped"
    M.start(service.name)
  end, 1600)
end

function M.set_profile(name, profile)
  local service = find_service(name)
  if not service then
    vim.notify("Unknown microservice: " .. tostring(name), vim.log.levels.WARN)
    return
  end
  profile_by_name[service.name] = profile
  vim.notify("Profile for '" .. service.name .. "' set to " .. profile, vim.log.levels.INFO)
  if active_process(service.name) then M.restart(service.name) end
end

function M.open_logs(name)
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    return
  end
  local log_file = log_by_name[service.name]
  if not log_file then
    log_file = service.log_file
    if not log_file or log_file == "" then
      log_file = vim.fn.stdpath("state") .. "/java-development-nvim/services/"
        .. service.name:gsub("[^%w_.-]", "_") .. ".log"
    elseif not log_file:match("^/") then
      log_file = service.path .. "/" .. log_file
    end
  end
  if vim.fn.filereadable(log_file) ~= 1 then
    vim.notify("No log file yet: " .. log_file, vim.log.levels.INFO)
    return
  end
  vim.cmd.edit(vim.fn.fnameescape(log_file))
end

function M.start_all()
  if #services == 0 then load_manifest() end
  for _, service in ipairs(services) do M.start(service.name) end
end

function M.stop_all()
  if #services == 0 then load_manifest() end
  for _, service in ipairs(services) do M.stop(service.name) end
end

function M.restart_all()
  M.stop_all()
  vim.defer_fn(function()
    for name, terminal in pairs(process_by_name) do
      if terminal and terminal.job_id then vim.fn.jobstop(terminal.job_id) end
    end
    process_by_name = {}
    health_by_name = {}
    M.start_all()
  end, 1600)
end

function M.toggle_terminal(name)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    return
  end
  local terminal = process_by_name[service.name]
  if not terminal then
    vim.notify("Microservice '" .. service.name .. "' is not running.", vim.log.levels.INFO)
    return
  end
  terminal:toggle()
end

function M.refresh_health(service)
  if not service or not service.health_url then
    if service then health_by_name[service.name] = active_process(service.name) and "Running" or "Stopped" end
    return
  end
  if not active_process(service.name) then
    health_by_name[service.name] = "Stopped"
    return
  end
  health_by_name[service.name] = "Checking"
  if vim.system then
    vim.system(
      { "curl", "--fail", "--silent", "--show-error", "--max-time", "2", service.health_url },
      { text = true },
      vim.schedule_wrap(function(out)
        health_by_name[service.name] = out.code == 0 and "Healthy" or "Unhealthy"
        if panel_buf and vim.api.nvim_buf_is_valid(panel_buf) then
          vim.bo[panel_buf].modifiable = true
          local lines = {}
          for _, item in ipairs(services) do
            local running = active_process(item.name)
            local status = health_by_name[item.name] or (running and "Running" or "Stopped")
            table.insert(lines, string.format("%-24s %-10s %s", item.name, status, item.path))
          end
          if #lines == 0 then table.insert(lines, "No Spring services detected") end
          vim.api.nvim_buf_set_lines(panel_buf, 7, -1, false, lines)
          vim.bo[panel_buf].modifiable = false
        end
      end)
    )
  end
end

function M.complete()
  if #services == 0 then load_manifest() end
  local names = {}
  for _, service in ipairs(services) do table.insert(names, service.name) end
  return names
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

local function selected_service()
  if not panel_win or not vim.api.nvim_win_is_valid(panel_win) then return nil end
  local row = vim.api.nvim_win_get_cursor(panel_win)[1]
  local index = row - 7
  if index < 1 or index > #services then return nil end
  return services[index]
end

function M.open()
  if panel_win and vim.api.nvim_win_is_valid(panel_win) then
    vim.api.nvim_set_current_win(panel_win)
    return
  end
  if #services == 0 then load_manifest() end
  source_win = vim.api.nvim_get_current_win()
  source_buf = vim.api.nvim_get_current_buf()

  for _, service in ipairs(services) do M.refresh_health(service) end
  local lines = {
    "Microservices Controller",
    "Workspace: " .. vim.fn.fnamemodify(workspace_root, ":t"),
    "Manifest: " .. (manifest_path and vim.fn.fnamemodify(manifest_path, ":~:.") or "auto-discovery"),
    "",
    "[r] Restart all   [a] Start all   [z] Stop all",
    "[s] Start [x] Stop [t] Terminal [o] Logs [e] Profile [R] Reload",
    "",
  }
  for _, service in ipairs(services) do
    local running = active_process(service.name)
    local status = health_by_name[service.name] or (running and "Running" or "Stopped")
    table.insert(lines, string.format("%-24s %-10s %s", service.name, status, service.path))
  end
  if #services == 0 then table.insert(lines, "No Spring services detected") end

  panel_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(panel_buf, 0, -1, false, lines)
  vim.bo[panel_buf].buftype = "nofile"
  vim.bo[panel_buf].bufhidden = "wipe"
  vim.bo[panel_buf].swapfile = false
  vim.bo[panel_buf].modifiable = false

  local width = math.min(100, math.max(60, vim.o.columns - 10))
  local height = math.min(#lines + 2, math.max(12, vim.o.lines - 4))
  panel_win = vim.api.nvim_open_win(panel_buf, true, {
    relative = "editor",
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = " Microservices ",
    title_pos = "center",
  })
  vim.wo[panel_win].cursorline = true
  vim.wo[panel_win].number = false
  vim.wo[panel_win].relativenumber = false
  vim.wo[panel_win].signcolumn = "no"
  vim.wo[panel_win].wrap = false

  local function selected_action(action)
    local service = selected_service()
    if not service then
      vim.notify("Select a service first.", vim.log.levels.WARN)
      return
    end
    action(service.name)
  end

  vim.keymap.set("n", "r", M.restart_all, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "a", M.start_all, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "z", M.stop_all, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "s", function() selected_action(M.start) end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "x", function() selected_action(M.stop) end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "t", function() selected_action(M.toggle_terminal) end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "o", function() selected_action(M.open_logs) end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "e", function()
    local service = selected_service()
    if not service then
      vim.notify("Select a service first.", vim.log.levels.WARN)
      return
    end
    vim.ui.select(service.profiles, { prompt = "Spring profile:" }, function(profile)
      if profile then M.set_profile(service.name, profile) end
    end)
  end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "R", function()
    close_panel()
    M.reload()
  end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "u", function()
    close_panel()
    M.open()
  end, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "q", close_panel, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "<Esc>", close_panel, { buffer = panel_buf, nowait = true, silent = true })
  vim.keymap.set("n", "<CR>", function()
    local service = selected_service()
    if service then
      if active_process(service.name) then M.toggle_terminal(service.name) else M.start(service.name) end
    end
  end, { buffer = panel_buf, nowait = true, silent = true })
end

return M
