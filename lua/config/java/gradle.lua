local utils = require "config.java.utils"
local build = require "config.java.build"
local M = {}

function M.run(task)
  local root = utils.project_root()
  local markers = { "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" }
  local is_project = false
  for _, marker in ipairs(markers) do
    if vim.fn.filereadable(root .. "/" .. marker) == 1 then is_project = true end
  end
  if not is_project then
    vim.notify("No Gradle build file found at project root: " .. root, vim.log.levels.WARN)
    return
  end
  local executable, err = utils.find_executable(root, "gradlew", "gradle")
  if not executable then
    vim.notify(err, vim.log.levels.ERROR)
    return
  end
  if task == "bootRun" then
    return utils.run_in_terminal(
      "cd " .. vim.fn.shellescape(root) .. " && " .. vim.fn.shellescape(executable) .. " " .. task,
      "Gradle"
    )
  end
  return build.run("Gradle", executable, { task }, root)
end

function M.reload()
  if vim.fn.exists ":JdtUpdateConfig" == 2 then
    vim.cmd "JdtUpdateConfig"
  else
    vim.notify("JDTLS is not attached; open a Java source file first", vim.log.levels.WARN)
  end
end

return M
