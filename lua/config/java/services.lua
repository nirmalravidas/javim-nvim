local utils = require "config.java.utils"
local M = {}

local workspace_root
local manifest_path
local services = {}
local process_by_name = {}
local health_by_name = {}
local health_monitoring = {}
local profile_by_name = {}
local log_by_name = {}
local starting = {}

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
  local depends_on = service.dependsOn or service.depends_on or {}
  if type(depends_on) == "string" then depends_on = { depends_on } end
  if type(depends_on) ~= "table" then depends_on = {} end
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
    depends_on = depends_on,
    health_interval = math.max(1, tonumber(service.healthInterval or service.health_interval) or 5),
    health_timeout = math.max(1, tonumber(service.healthTimeout or service.health_timeout) or 60),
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

local function service_map()
  local by_name = {}
  for _, service in ipairs(services) do
    by_name[service.name] = service
  end
  return by_name
end

local function topological_order(target_name)
  local by_name = service_map()
  local order, visiting, visited = {}, {}, {}

  local function visit(service)
    if visiting[service.name] then
      return false, "Dependency cycle includes '" .. service.name .. "'."
    end
    if visited[service.name] then return true end
    visiting[service.name] = true
    for _, dependency_name in ipairs(service.depends_on) do
      local dependency = by_name[dependency_name]
      if not dependency then
        return false, "Service '" .. service.name .. "' depends on unknown service '" .. dependency_name .. "'."
      end
      local ok, err = visit(dependency)
      if not ok then return false, err end
    end
    visiting[service.name] = nil
    visited[service.name] = true
    order[#order + 1] = service
    return true
  end

  if target_name then
    local target = by_name[target_name]
    if not target then return nil, "Unknown microservice: " .. target_name end
    local ok, err = visit(target)
    if not ok then return nil, err end
  else
    for _, service in ipairs(services) do
      local ok, err = visit(service)
      if not ok then return nil, err end
    end
  end
  return order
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

local function launch_service(service)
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
  return terminal
end

local function render_health_status()
  if not panel_buf or not vim.api.nvim_buf_is_valid(panel_buf) then return end
  local lines = {}
  for _, service in ipairs(services) do
    local running = active_process(service.name)
    local status = health_by_name[service.name] or (running and "Running" or "Stopped")
    table.insert(lines, string.format("%-24s %-10s %s", service.name, status, service.path))
  end
  if #lines == 0 then table.insert(lines, "No Spring services detected") end
  vim.bo[panel_buf].modifiable = true
  vim.api.nvim_buf_set_lines(panel_buf, 7, -1, false, lines)
  vim.bo[panel_buf].modifiable = false
end

local function probe_health(service, callback)
  if not active_process(service.name) then
    health_by_name[service.name] = "Stopped"
    render_health_status()
    callback(false)
    return
  end
  if not service.health_url then
    health_by_name[service.name] = "Running"
    render_health_status()
    callback(true)
    return
  end
  if vim.fn.executable("curl") ~= 1 then
    health_by_name[service.name] = "Health unavailable"
    render_health_status()
    vim.notify("curl is required to check health for '" .. service.name .. "'.", vim.log.levels.ERROR)
    callback(false, "curl unavailable")
    return
  end

  health_by_name[service.name] = "Checking"
  render_health_status()
  local expected_terminal = process_by_name[service.name]
  vim.system(
    { "curl", "--fail", "--silent", "--show-error", "--max-time", "2", service.health_url },
    { text = true },
    vim.schedule_wrap(function(result)
      if process_by_name[service.name] ~= expected_terminal or not active_process(service.name) then
        health_by_name[service.name] = "Stopped"
        render_health_status()
        callback(false)
        return
      end
      local healthy = result.code == 0
      health_by_name[service.name] = healthy and "Healthy" or "Unhealthy"
      render_health_status()
      callback(healthy)
    end)
  )
end

local function wait_for_ready(service, deadline, callback)
  if not active_process(service.name) then
    health_by_name[service.name] = "Stopped"
    render_health_status()
    callback(false)
    return
  end
  if not service.health_url then
    health_by_name[service.name] = "Running"
    render_health_status()
    callback(true)
    return
  end
  if vim.uv.now() >= deadline then
    health_by_name[service.name] = "Unhealthy"
    render_health_status()
    vim.notify(
      "Timed out waiting for health check on '" .. service.name .. "' (" .. service.health_url .. ").",
      vim.log.levels.ERROR
    )
    callback(false)
    return
  end

  probe_health(service, function(healthy, probe_error)
    if healthy then
      callback(true)
    elseif probe_error then
      callback(false, probe_error)
    elseif vim.uv.now() >= deadline then
      wait_for_ready(service, deadline, callback)
    else
      vim.defer_fn(function()
        wait_for_ready(service, deadline, callback)
      end, service.health_interval * 1000)
    end
  end)
end

local function start_health_monitor(service)
  if not service.health_url or health_monitoring[service.name] then return end
  if vim.fn.executable("curl") ~= 1 then return end
  local monitor_token = {}
  health_monitoring[service.name] = monitor_token
  local function poll()
    if health_monitoring[service.name] ~= monitor_token then return end
    if not active_process(service.name) then
      health_monitoring[service.name] = nil
      render_health_status()
      return
    end
    probe_health(service, function(_, probe_error)
      if health_monitoring[service.name] ~= monitor_token then return end
      if probe_error then
        health_monitoring[service.name] = nil
        return
      end
      vim.defer_fn(poll, service.health_interval * 1000)
    end)
  end
  vim.defer_fn(poll, 0)
end

local function start_sequence(order, callback)
  for _, service in ipairs(order) do
    if starting[service.name] then
      vim.notify("Microservice '" .. service.name .. "' is already starting.", vim.log.levels.WARN)
      if callback then callback(false) end
      return false
    end
  end
  for _, service in ipairs(order) do
    starting[service.name] = true
  end

  local function finish(success, failed_service)
    for _, service in ipairs(order) do
      starting[service.name] = nil
      if active_process(service.name) then start_health_monitor(service) end
    end
    if success then
      vim.notify("Microservice startup sequence completed.", vim.log.levels.INFO)
    elseif failed_service then
      vim.notify("Startup stopped because '" .. failed_service.name .. "' did not become ready.", vim.log.levels.ERROR)
    end
    if callback then callback(success) end
  end

  local function start_at(index)
    local service = order[index]
    if not service then
      finish(true)
      return
    end
    if active_process(service.name) then
      wait_for_ready(service, vim.uv.now() + service.health_timeout * 1000, function(ready)
        if ready then start_at(index + 1) else finish(false, service) end
      end)
      return
    end

    local terminal = launch_service(service)
    if not terminal then
      finish(false, service)
      return
    end
    if not service.health_url then
      health_by_name[service.name] = "Running"
      render_health_status()
      start_at(index + 1)
      return
    end
    wait_for_ready(service, vim.uv.now() + service.health_timeout * 1000, function(ready)
      if ready then start_at(index + 1) else finish(false, service) end
    end)
  end

  start_at(1)
  return true
end

function M.start(name)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    return false
  end
  local order, err = topological_order(service.name)
  if not order then
    vim.notify(err, vim.log.levels.ERROR)
    return false
  end
  return start_sequence(order)
end

local function stop_process(service, callback)
  health_monitoring[service.name] = nil
  local terminal = process_by_name[service.name]
  if not terminal or not terminal.job_id or not active_process(service.name) then
    process_by_name[service.name] = nil
    health_by_name[service.name] = "Stopped"
    render_health_status()
    callback(true)
    return
  end

  vim.api.nvim_chan_send(terminal.job_id, "\003")
  local attempts = 0
  local function check_exit()
    if vim.fn.jobwait({ terminal.job_id }, 0)[1] ~= -1 then
      process_by_name[service.name] = nil
      health_by_name[service.name] = "Stopped"
      render_health_status()
      callback(true)
      return
    end
    attempts = attempts + 1
    if attempts < 15 then
      vim.defer_fn(check_exit, 100)
      return
    end

    vim.fn.jobstop(terminal.job_id)
    vim.defer_fn(function()
      local stopped = vim.fn.jobwait({ terminal.job_id }, 0)[1] ~= -1
      if stopped then
        process_by_name[service.name] = nil
        health_by_name[service.name] = "Stopped"
      else
        health_by_name[service.name] = "Stop failed"
        vim.notify("Could not stop microservice '" .. service.name .. "'.", vim.log.levels.ERROR)
      end
      render_health_status()
      callback(stopped)
    end, 200)
  end
  vim.defer_fn(check_exit, 100)
end

local function stop_sequence(order, callback)
  local success = true
  local function stop_at(index)
    local service = order[index]
    if not service then
      if callback then callback(success) end
      return
    end
    stop_process(service, function(stopped)
      success = success and stopped
      stop_at(index - 1)
    end)
  end
  stop_at(#order)
end

local function depends_on(service, target_name, visited)
  visited = visited or {}
  if visited[service.name] then return false end
  visited[service.name] = true
  for _, dependency_name in ipairs(service.depends_on) do
    if dependency_name == target_name then return true end
    local dependency = find_service(dependency_name)
    if dependency and depends_on(dependency, target_name, visited) then return true end
  end
  return false
end

function M.stop(name, callback)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    if callback then callback(false) end
    return false
  end

  for _, candidate in ipairs(services) do
    if candidate.name ~= service.name
      and (active_process(candidate.name) or starting[candidate.name])
      and depends_on(candidate, service.name) then
      vim.notify(
        "Stop dependent service '" .. candidate.name .. "' before stopping '" .. service.name .. "'.",
        vim.log.levels.WARN
      )
      if callback then callback(false) end
      return false
    end
  end
  stop_process(service, callback or function() end)
  return true
end

function M.restart(name)
  if #services == 0 then load_manifest() end
  local service = find_service(name)
  if not service then
    vim.notify(name and ("Unknown microservice: " .. name) or "Select a service name.", vim.log.levels.WARN)
    return nil
  end
  if not active_process(service.name) then return M.start(service.name) end

  return M.stop(service.name, function(stopped)
    if stopped then M.start(service.name) end
  end)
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
  local order, err = topological_order()
  if not order then
    vim.notify(err, vim.log.levels.ERROR)
    return false
  end
  return start_sequence(order)
end

function M.stop_all(callback)
  if #services == 0 then load_manifest() end
  local order, err = topological_order()
  if not order then
    vim.notify("Invalid dependency graph; stopping in reverse manifest order. " .. err, vim.log.levels.WARN)
    order = vim.deepcopy(services)
  end
  stop_sequence(order, callback)
  return true
end

function M.restart_all()
  M.stop_all(function(stopped)
    if stopped then
      M.start_all()
    else
      vim.notify("Not restarting services because one or more services failed to stop.", vim.log.levels.ERROR)
    end
  end)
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
  if service then probe_health(service, function() end) end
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

  for _, service in ipairs(services) do
    if active_process(service.name) and service.health_url then
      start_health_monitor(service)
    else
      M.refresh_health(service)
    end
  end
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
