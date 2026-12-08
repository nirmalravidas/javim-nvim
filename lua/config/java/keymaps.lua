local map = vim.keymap.set
local function java_map(lhs, rhs, desc) map("n", lhs, rhs, { desc = desc, silent = true }) end

java_map("<Leader>jb", "<Cmd>JdtUpdateConfig<CR>", "Java: reload project")
java_map("<Leader>jn", "<Cmd>JavaCreate<CR>", "Java: create type or test")
java_map("<Leader>jG", "<Nop>", "Java: generate")
java_map("<Leader>jGx", "<Cmd>JavaCodeAction<CR>", "Java: all code actions")
java_map("<Leader>jGc", "<Cmd>JavaGenerateConstructor<CR>", "Java: generate constructor")
java_map("<Leader>jGa", "<Cmd>JavaGenerateAccessors<CR>", "Java: generate getters/setters")
java_map("<Leader>jGt", "<Cmd>JavaGenerateToString<CR>", "Java: generate toString")
java_map("<Leader>jGe", "<Cmd>JavaGenerateEqualsHashCode<CR>", "Java: generate equals/hashCode")
java_map("<Leader>jGo", "<Cmd>JavaGenerateOverrides<CR>", "Java: generate overrides")
java_map("<Leader>jGd", "<Cmd>JavaGenerateDelegates<CR>", "Java: generate delegates")
java_map("<Leader>jr", function() require("dap").continue() end, "Java: debug main")
java_map("<Leader>jtC", function() require("jdtls").test_class() end, "Java test: run/debug class")
java_map("<Leader>jtM", function() require("jdtls").test_nearest_method() end, "Java test: run/debug method")
java_map("<Leader>jrv", function() require("jdtls").extract_variable() end, "Java refactor: extract variable")
java_map("<Leader>jrm", function() require("jdtls").extract_method(true) end, "Java refactor: extract method")
java_map("<Leader>jrM", function() require("jdtls").extract_constant() end, "Java refactor: extract constant")

java_map(
  "<Leader>jo",
  function() vim.lsp.buf.code_action { context = { only = { "source.organizeImports" } }, apply = true } end,
  "Java: organize imports"
)
java_map("<Leader>jf", function() vim.lsp.buf.format { async = true } end, "Java: format")

java_map("<Leader>jmc", "<Cmd>JavaMavenClean<CR>", "Maven: clean")
java_map("<Leader>jmb", "<Cmd>JavaMavenCompile<CR>", "Maven: compile")
java_map("<Leader>jmt", "<Cmd>JavaMavenTest<CR>", "Maven: test")
java_map("<Leader>jmp", "<Cmd>JavaMavenPackage<CR>", "Maven: package")
java_map("<Leader>jmi", "<Cmd>JavaMavenInstall<CR>", "Maven: install")
java_map("<Leader>jmu", "<Cmd>JavaMavenReload<CR>", "Maven: reload project")

java_map("<Leader>jgt", "<Cmd>JavaGradleTasks<CR>", "Gradle: tasks")
java_map("<Leader>jgb", "<Cmd>JavaGradleBuild<CR>", "Gradle: build")
java_map("<Leader>jgm", "<Cmd>JavaGradleTest<CR>", "Gradle: test")
java_map("<Leader>jgc", "<Cmd>JavaGradleClean<CR>", "Gradle: clean")
java_map("<Leader>jgu", "<Cmd>JavaGradleReload<CR>", "Gradle: reload project")

java_map("<Leader>jsc", "<Cmd>JavaSpringController<CR>", "Spring: open controller")
java_map("<Leader>jsr", "<Cmd>JavaSpringRun<CR>", "Spring: run")
java_map("<Leader>jsd", "<Cmd>JavaSpringDebug<CR>", "Spring: debug")
java_map("<Leader>jss", "<Cmd>JavaSpringStop<CR>", "Spring: stop")
java_map("<Leader>jst", "<Cmd>JavaSpringTerminal<CR>", "Spring: hide/show run terminal")

java_map("<Leader>jdb", function() require("dap").toggle_breakpoint() end, "DAP: toggle breakpoint")
java_map("<Leader>jdc", function() require("dap").continue() end, "DAP: continue")
java_map("<Leader>jdO", function() require("dap").step_over() end, "DAP: step over")
java_map("<Leader>jdI", function() require("dap").step_into() end, "DAP: step into")
java_map("<Leader>jdU", function() require("dap").step_out() end, "DAP: step out")
java_map("<Leader>jdR", function() require("dap").restart() end, "DAP: restart")
java_map("<Leader>jdX", function() require("dap").terminate() end, "DAP: stop")
java_map("<Leader>jdu", function() require("dapui").toggle() end, "DAP: toggle UI")
