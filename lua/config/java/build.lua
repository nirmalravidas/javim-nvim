local M = {}

local active_run
local last_buffer
local last_window
local last_result
local max_output_lines = 5000

local function open_output(bufnr, title)
  if last_window and vim.api.nvim_win_is_valid(last_window) and vim.api.nvim_win_get_buf(last_window) == bufnr then
    vim.api.nvim_set_current_win(last_window)
    return
  end
  if last_window and vim.api.nvim_win_is_valid(last_window) then vim.api.nvim_win_close(last_window, true) end
  local width = math.min(120, math.max(20, vim.o.columns - 4))
  local height = math.min(20, math.max(6, vim.o.lines - 4))
  last_window = vim.api.nvim_open_win(bufnr, true, {
    relative = "editor",
    row = math.max(0, vim.o.lines - height - 2),
    col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    width = width,
    height = height,
    style = "minimal",
    border = "rounded",
    title = " " .. title .. " ",
    title_pos = "center",
  })
  local output_window = last_window
  vim.wo[output_window].wrap = false
  vim.wo[output_window].cursorline = false
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_win_is_valid(output_window) then vim.api.nvim_win_close(output_window, true) end
    if last_window == output_window then last_window = nil end
  end, { buffer = bufnr, nowait = true, silent = true, desc = "Close build output" })
  vim.keymap.set("n", "<C-c>", function()
    if active_run and active_run.process then active_run.process:kill(15) end
  end, { buffer = bufnr, nowait = true, silent = true, desc = "Cancel build" })
end

local function append_line(state, line)
  if vim.api.nvim_buf_is_valid(state.bufnr) then
    vim.bo[state.bufnr].modifiable = true
    vim.api.nvim_buf_set_lines(state.bufnr, -1, -1, false, { line })
    local count = vim.api.nvim_buf_line_count(state.bufnr)
    if count > max_output_lines then vim.api.nvim_buf_set_lines(state.bufnr, 1, count - max_output_lines + 1, false, {}) end
    vim.bo[state.bufnr].modifiable = false
    if last_window and vim.api.nvim_win_is_valid(last_window) and vim.api.nvim_win_get_buf(last_window) == state.bufnr then
      vim.api.nvim_win_set_cursor(last_window, { vim.api.nvim_buf_line_count(state.bufnr), 0 })
    end
  end
end

local function diagnostic_from_line(line, root)
  local filename, row, column, message = line:match("^(.*%.java):%[(%d+),(%d+)%]%s*(.*)$")
  local severity
  if filename then
    severity = line:find("%[WARNING%]", 1, false) and "W" or "E"
    message = message:gsub("^%[ERROR%]%s*", ""):gsub("^%[WARNING%]%s*", "")
  else
    filename, row, column, severity, message =
      line:match("^(.*%.java):(%d+):(%d+):%s*(%a+):%s*(.*)$")
    if not filename then
      filename, row, severity, message = line:match("^(.*%.java):(%d+):%s*(%a+):%s*(.*)$")
      column = 1
    end
    severity = severity and severity:lower():sub(1, 1):upper()
  end
  if not filename then return nil end
  if filename:sub(1, 1) ~= "/" then filename = root .. "/" .. filename end
  return {
    filename = vim.fs.normalize(filename),
    lnum = tonumber(row),
    col = tonumber(column),
    type = severity == "W" and "W" or "E",
    text = message,
  }
end

local function consume_chunk(state, stream, data)
  local combined = (state.pending[stream] or "") .. data
  local chunks = vim.split(combined, "\n", { plain = true })
  state.pending[stream] = table.remove(chunks) or ""
  for _, line in ipairs(chunks) do
    append_line(state, line)
    local diagnostic = diagnostic_from_line(line, state.root)
    if diagnostic then state.diagnostics[#state.diagnostics + 1] = diagnostic end
  end
end

local function output_handler(state, stream)
  return function(err, data)
    vim.schedule(function()
      if err then
        append_line(state, stream .. " stream error: " .. err)
      elseif data then
        consume_chunk(state, stream, data)
      end
    end)
  end
end

local function finish(state, result)
  for _, stream in ipairs { "stdout", "stderr" } do
    local pending = state.pending[stream]
    if pending and pending ~= "" then
      append_line(state, pending)
      local diagnostic = diagnostic_from_line(pending, state.root)
      if diagnostic then state.diagnostics[#state.diagnostics + 1] = diagnostic end
    end
  end

  append_line(state, string.format("Process exited with code %d.", result.code))
  if active_run == state then active_run = nil end
  last_result = {
    title = state.title,
    code = result.code,
    diagnostics = #state.diagnostics,
    completed_at = os.time(),
  }

  vim.fn.setqflist({}, "r", {
    title = state.title .. " diagnostics",
    items = state.diagnostics,
  })
  if result.code ~= 0 then
    vim.notify(
      string.format("%s failed (exit code %d); %d source diagnostic(s) found.", state.title, result.code, #state.diagnostics),
      vim.log.levels.ERROR
    )
    if #state.diagnostics > 0 then vim.cmd.copen() end
  else
    vim.notify(
      string.format("%s completed successfully; %d source diagnostic(s) found.", state.title, #state.diagnostics),
      vim.log.levels.INFO
    )
  end
  if state.on_complete then state.on_complete(result) end
end

function M.run(tool, executable, args, root, on_complete)
  if active_run then
    vim.notify(active_run.title .. " is still running. Close or cancel it before starting another build.", vim.log.levels.WARN)
    open_output(active_run.bufnr, active_run.title)
    return nil
  end

  local command = { executable }
  vim.list_extend(command, args)
  local title = tool .. " " .. table.concat(args, " ")
  local bufnr = vim.api.nvim_create_buf(false, true)
  vim.bo[bufnr].buftype = "nofile"
  vim.bo[bufnr].bufhidden = "hide"
  vim.bo[bufnr].swapfile = false
  vim.bo[bufnr].modifiable = true

  local state = {
    bufnr = bufnr,
    diagnostics = {},
    pending = {},
    root = root,
    title = title,
    on_complete = on_complete,
  }
  last_buffer = bufnr
  active_run = state
  append_line(state, "$ " .. table.concat(command, " "))
  append_line(state, "Running in " .. root)
  open_output(bufnr, title)

  local ok, process = pcall(vim.system, command, {
    cwd = root,
    text = true,
    stdout = output_handler(state, "stdout"),
    stderr = output_handler(state, "stderr"),
  }, vim.schedule_wrap(function(result) finish(state, result) end))
  if not ok then
    active_run = nil
    append_line(state, "Could not start build command: " .. tostring(process))
    last_result = { title = title, error = tostring(process), completed_at = os.time() }
    vim.notify("Could not start " .. title .. ": " .. tostring(process), vim.log.levels.ERROR)
    if on_complete then on_complete { error = tostring(process) } end
    return nil
  end
  state.process = process
  return process
end

function M.open_last()
  if not last_buffer or not vim.api.nvim_buf_is_valid(last_buffer) then
    vim.notify("No build output is available yet.", vim.log.levels.INFO)
    return
  end
  open_output(last_buffer, "Build output")
end

function M.status_snapshot()
  return {
    running = active_run ~= nil,
    title = active_run and active_run.title or nil,
    last_result = vim.deepcopy(last_result),
  }
end

return M
