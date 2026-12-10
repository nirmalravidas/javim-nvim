local M = {}

function M.project_root(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(bufnr)
  local start = name ~= "" and vim.fs.dirname(name) or vim.fn.getcwd()
  local markers = {
    "pom.xml",
    "mvnw",
    "gradlew",
    "build.gradle",
    "build.gradle.kts",
    "settings.gradle",
    "settings.gradle.kts",
    ".git",
  }
  return vim.fs.root(start, markers) or vim.fn.getcwd()
end

function M.find_executable(root, wrapper, fallback)
  local candidate = root .. "/" .. wrapper
  if vim.fn.executable(candidate) == 1 then return candidate end
  local fallback_path = vim.fn.exepath(fallback)
  if fallback_path ~= "" then return fallback_path end
  return nil, string.format(
    "Could not find an executable %s wrapper or '%s' command. Check wrapper permissions or install %s.",
    wrapper,
    fallback,
    fallback
  )
end

function M.run_in_terminal(command, title)
  local ok, terminal = pcall(require, "toggleterm.terminal")
  if not ok then
    vim.notify("Toggleterm is not available", vim.log.levels.ERROR)
    return
  end
  local instance = terminal.Terminal:new {
    cmd = command,
    direction = "float",
    hidden = true,
    close_on_exit = false,
  }
  instance:toggle()
  return instance
end

return M
