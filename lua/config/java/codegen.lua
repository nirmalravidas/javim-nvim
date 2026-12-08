local M = {}

local function action_title(action)
  if action.title then return action.title end
  if type(action.command) == "table" then
    return action.command.title or action.command.command or ""
  end
  return type(action.command) == "string" and action.command or ""
end

local function open_action_menu(patterns)
  local clients = vim.lsp.get_clients({ bufnr = 0, name = "jdtls" })
  if #clients == 0 then
    vim.notify("JDTLS is not attached to this Java buffer", vim.log.levels.WARN)
    return
  end

  vim.lsp.buf.code_action({
    filter = function(action, client_id)
      local client = vim.lsp.get_client_by_id(client_id)
      if not client or client.name ~= "jdtls" then return false end
      if not patterns then return true end

      local title = action_title(action):lower()
      for _, pattern in ipairs(patterns) do
        if title:find(pattern, 1, true) then return true end
      end
      return false
    end,
  })
end

function M.all()
  open_action_menu()
end

function M.constructor()
  open_action_menu({ "constructor" })
end

function M.accessors()
  open_action_menu({ "getter", "setter", "accessor" })
end

function M.to_string()
  open_action_menu({ "tostring" })
end

function M.equals_hash_code()
  open_action_menu({ "equals", "hashcode" })
end

function M.overrides()
  open_action_menu({ "override", "implement" })
end

function M.delegates()
  open_action_menu({ "delegate" })
end

function M.logger()
  open_action_menu({ "logger" })
end

return M
