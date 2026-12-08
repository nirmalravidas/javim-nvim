local utils = require "config.java.utils"
local M = {}

local function executable(root) return utils.find_executable(root, "mvnw", "mvn") end

function M.run(goal)
  local root = utils.project_root()
  local pom = root .. "/pom.xml"
  if vim.fn.filereadable(pom) ~= 1 then
    vim.notify("No pom.xml found at project root: " .. root, vim.log.levels.WARN)
    return
  end
  return utils.run_in_terminal(
    "cd " .. vim.fn.shellescape(root) .. " && " .. vim.fn.shellescape(executable(root)) .. " " .. goal,
    "Maven"
  )
end

function M.reload()
  if vim.fn.exists ":JdtUpdateConfig" == 2 then
    vim.cmd "JdtUpdateConfig"
  else
    vim.notify("JDTLS is not attached; open a Java source file first", vim.log.levels.WARN)
  end
end

return M
