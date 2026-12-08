local utils = require "config.java.utils"
local build = require "config.java.build"
local M = {}

function M.run(goal)
  local root = utils.project_root()
  local pom = root .. "/pom.xml"
  if vim.fn.filereadable(pom) ~= 1 then
    vim.notify("No pom.xml found at project root: " .. root, vim.log.levels.WARN)
    return
  end
  local executable, err = utils.find_executable(root, "mvnw", "mvn")
  if not executable then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  if goal == "spring-boot:run" then
    return utils.run_in_terminal(
      "cd " .. vim.fn.shellescape(root) .. " && " .. vim.fn.shellescape(executable) .. " " .. goal,
      "Maven"
    )
  end
  return build.run("Maven", executable, { goal }, root)
end

function M.reload()
  if vim.fn.exists ":JdtUpdateConfig" == 2 then
    vim.cmd "JdtUpdateConfig"
  else
    vim.notify("JDTLS is not attached; open a Java source file first", vim.log.levels.WARN)
  end
end

return M
