local maven = require "config.java.maven"
local gradle = require "config.java.gradle"
local java_files = require "config.java.files"
local codegen = require "config.java.codegen"
local spring = require "config.java.spring"

vim.api.nvim_create_user_command("JavaCodeAction", codegen.all, {
  desc = "Show Java code actions",
})
vim.api.nvim_create_user_command("JavaGenerateConstructor", codegen.constructor, {
  desc = "Generate Java constructor",
})
vim.api.nvim_create_user_command("JavaGenerateAccessors", codegen.accessors, {
  desc = "Generate Java getters and setters",
})
vim.api.nvim_create_user_command("JavaGenerateToString", codegen.to_string, {
  desc = "Generate Java toString method",
})
vim.api.nvim_create_user_command("JavaGenerateEqualsHashCode", codegen.equals_hash_code, {
  desc = "Generate Java equals and hashCode methods",
})
vim.api.nvim_create_user_command("JavaGenerateOverrides", codegen.overrides, {
  desc = "Generate Java overrides or implementations",
})
vim.api.nvim_create_user_command("JavaGenerateDelegates", codegen.delegates, {
  desc = "Generate Java delegate methods",
})

vim.api.nvim_create_user_command("JavaCreate", function(opts) java_files.create_interactive(opts.args) end, {
  nargs = "?",
  complete = function() return { "class", "interface", "enum", "record", "annotation", "test" } end,
  desc = "Create a Java type or JUnit test",
})

vim.api.nvim_create_user_command("JavaMavenClean", function() maven.run "clean" end, {})
vim.api.nvim_create_user_command("JavaMavenCompile", function() maven.run "compile" end, {})
vim.api.nvim_create_user_command("JavaMavenTest", function() maven.run "test" end, {})
vim.api.nvim_create_user_command("JavaMavenPackage", function() maven.run "package" end, {})
vim.api.nvim_create_user_command("JavaMavenInstall", function() maven.run "install" end, {})
vim.api.nvim_create_user_command("JavaMavenReload", maven.reload, {})

vim.api.nvim_create_user_command("JavaGradleTasks", function() gradle.run "tasks" end, {})
vim.api.nvim_create_user_command("JavaGradleBuild", function() gradle.run "build" end, {})
vim.api.nvim_create_user_command("JavaGradleTest", function() gradle.run "test" end, {})
vim.api.nvim_create_user_command("JavaGradleClean", function() gradle.run "clean" end, {})
vim.api.nvim_create_user_command("JavaGradleBootRun", function() gradle.run "bootRun" end, {})
vim.api.nvim_create_user_command("JavaGradleReload", gradle.reload, {})

vim.api.nvim_create_user_command("JavaSpringRun", spring.run, {})
vim.api.nvim_create_user_command("JavaSpringDebug", spring.debug, {})
vim.api.nvim_create_user_command("JavaSpringStop", spring.stop, {})
vim.api.nvim_create_user_command("JavaSpringTerminal", spring.toggle_terminal, {})
vim.api.nvim_create_user_command("JavaSpringController", spring.open, {})
