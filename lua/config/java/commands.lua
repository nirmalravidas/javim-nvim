local maven = require "config.java.maven"
local gradle = require "config.java.gradle"
local build = require "config.java.build"
local java_files = require "config.java.files"
local codegen = require "config.java.codegen"
local spring = require "config.java.spring"
local services = require "config.java.services"
local tests = require "config.java.tests"
local infrastructure = require "config.java.infrastructure"
local jdtls = require "config.java.jdtls"
local dashboard = require "config.java.dashboard"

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
vim.api.nvim_create_user_command("JavaGenerateLogger", codegen.logger, {
  desc = "Generate a logger field using JDTLS code actions",
})

vim.api.nvim_create_user_command("JavaCreate", function(opts) java_files.create_interactive(opts.args) end, {
  nargs = "?",
  complete = function() return { "class", "interface", "enum", "record", "annotation", "test" } end,
  desc = "Create a Java type or JUnit test",
})

vim.api.nvim_create_user_command("JavaJdtlsRestart", function()
  jdtls.restart(vim.api.nvim_get_current_buf())
end, {
  desc = "Restart JDTLS for the current Java project",
})
vim.api.nvim_create_user_command("JavaJdtlsStatus", function()
  jdtls.status(vim.api.nvim_get_current_buf())
end, {
  desc = "Show JDTLS status for the current buffer",
})
vim.api.nvim_create_user_command("JavaDashboard", dashboard.open, {
  desc = "Open the Java workspace dashboard",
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
vim.api.nvim_create_user_command("JavaBuildOutput", build.open_last, {
  desc = "Reopen the latest Maven/Gradle build output",
})

vim.api.nvim_create_user_command("JavaSpringRun", spring.run, {})
vim.api.nvim_create_user_command("JavaSpringDebug", spring.debug, {})
vim.api.nvim_create_user_command("JavaSpringStop", spring.stop, {})
vim.api.nvim_create_user_command("JavaSpringTerminal", spring.toggle_terminal, {})
vim.api.nvim_create_user_command("JavaSpringController", spring.open, {})

vim.api.nvim_create_user_command("JavaMicroservicesController", services.open, {
  desc = "Open the microservices controller",
})
vim.api.nvim_create_user_command("JavaMicroservicesReload", services.reload, {
  desc = "Reload the microservices manifest",
})
vim.api.nvim_create_user_command("JavaMicroservicesStartAll", services.start_all, {
  desc = "Start all registered microservices",
})
vim.api.nvim_create_user_command("JavaMicroservicesStopAll", services.stop_all, {
  desc = "Stop all running microservices",
})
vim.api.nvim_create_user_command("JavaMicroservicesRestartAll", services.restart_all, {
  desc = "Restart all registered microservices",
})
vim.api.nvim_create_user_command("JavaMicroservicesTestAll", tests.run_workspace, {
  desc = "Run tests sequentially for all Maven/Gradle microservices",
})
vim.api.nvim_create_user_command("JavaMicroservicesDebug", function(opts)
  services.debug(opts.args)
end, {
  nargs = "?",
  complete = services.complete,
  desc = "Attach the Java debugger to a configured service",
})
vim.api.nvim_create_user_command("JavaMicroservicesStart", function(opts)
  services.start(opts.args)
end, {
  nargs = "?",
  complete = services.complete,
  desc = "Start one microservice",
})
vim.api.nvim_create_user_command("JavaMicroservicesStop", function(opts)
  services.stop(opts.args)
end, {
  nargs = "?",
  complete = services.complete,
  desc = "Stop one microservice",
})
vim.api.nvim_create_user_command("JavaMicroservicesTerminal", function(opts)
  services.toggle_terminal(opts.args)
end, {
  nargs = "?",
  complete = services.complete,
  desc = "Show or hide one microservice terminal",
})
vim.api.nvim_create_user_command("JavaMicroservicesRestart", function(opts)
  services.restart(opts.args)
end, {
  nargs = "?",
  complete = services.complete,
  desc = "Restart one microservice",
})
vim.api.nvim_create_user_command("JavaMicroservicesLogs", function(opts)
  services.open_logs(opts.args)
end, {
  nargs = "?",
  complete = services.complete,
  desc = "Open one microservice log",
})

vim.api.nvim_create_user_command("JavaTestResults", tests.open_results, {
  desc = "Open Java test results",
})
vim.api.nvim_create_user_command("JavaTestStatus", tests.status, {
  desc = "Show Java test and DAP status",
})
vim.api.nvim_create_user_command("JavaTestRunAll", tests.run_all, {
  desc = "Run all project tests",
})
vim.api.nvim_create_user_command("JavaTestExplorer", tests.open_explorer, {
  desc = "Browse test results and rerun selected tests",
})

vim.api.nvim_create_user_command("JavaDockerStatus", infrastructure.status, {
  desc = "Show Docker and Compose status",
})
vim.api.nvim_create_user_command("JavaDockerComposeUp", infrastructure.compose_up, {
  desc = "Start Docker Compose services",
})
vim.api.nvim_create_user_command("JavaDockerComposeDown", infrastructure.compose_down, {
  desc = "Stop Docker Compose services",
})
vim.api.nvim_create_user_command("JavaDockerComposeRestart", infrastructure.compose_restart, {
  desc = "Restart Docker Compose services",
})
vim.api.nvim_create_user_command("JavaDockerComposePs", infrastructure.compose_ps, {
  desc = "Show Docker Compose services",
})
vim.api.nvim_create_user_command("JavaDockerComposeLogs", infrastructure.compose_logs, {
  desc = "Show Docker Compose logs",
})
vim.api.nvim_create_user_command("JavaDockerComposePull", infrastructure.compose_pull, {
  desc = "Pull Docker Compose images",
})
