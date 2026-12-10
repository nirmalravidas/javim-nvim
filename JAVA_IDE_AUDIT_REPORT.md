# Java IDE Audit Report

Original audit date: 2026-12-08

Original repository state inspected: commit `fe532f24a332c5f86d781cb34d3c0f53a`, branch `main`

The original audit was read-only; the report was subsequently updated after
microservices, test/DAP status, and Docker Compose features were implemented.
The implementation update did not install dependencies or start services.
Read-only Lua syntax and command-registration checks passed.
Sections describing the pre-implementation state are historical; use the
current comparison below for the present configuration.

## Current IDE Comparison (2026-12-09)

Compared with the current configuration at commit `f751e17`:

The status tables in this review describe the current source, not the original
baseline. `IMPLEMENTED` means a source implementation exists; it does not by
itself mean the workflow was exercised end to end. `PARTIAL` marks limited
coverage, `CONFIGURED (runtime unverified)` means configuration exists without
end-to-end evidence, `NOT VERIFIED` marks an evidence gap, and `MISSING` means
no corresponding implementation was found.

- `JavaDashboard` is implemented. It reports project-scoped JDTLS/DAP status,
  build and test summaries, microservice state, and Docker Compose status.
  Its contents are a refreshable snapshot, not a live IDE-wide service view.
- The Spring controller supports run/debug/stop and terminal visibility.
  `<C-q>` now toggles the run terminal from its terminal buffer and the buffer
  that started it; temporary mappings are removed when the process exits.
- Java DAP launch configurations now use `internalConsole` to avoid the
  integrated-terminal launch timeout recorded in earlier local logs. Programs
  that read interactive standard input need another terminal-based
  configuration.
- Dashboard JDTLS status now matches active clients by normalized project
  root, rather than checking the temporary dashboard buffer.
- Finite Maven/Gradle goals use an asynchronous output window, report exit
  status, and parse common Java compiler diagnostics. The wrapper helper checks
  executable permission and falls back to an executable system command.
- The Snacks startup-dashboard override in `lua/plugins/user.lua` is still
  disabled by the file's early return. This is separate from `JavaDashboard`.

Verification is mixed: the latest changes passed Lua syntax and focused mock
checks for project-root JDTLS status, DAP console override propagation, and
Spring terminal keymap cleanup. Previously reviewed local runtime logs recorded
Java debug terminal launch timeouts and a duplicate `org.objectweb.asm` bundle
while loading JDTLS extensions; those log findings were not reproduced during
this source-only review. The internal-console change has not yet been verified
with a fresh end-to-end Spring debug session; Java test-extension loading also
needs follow-up.

## 1. Executive Summary

The project is a focused, modular AstroNvim Java profile rather than a complete Java IDE. In addition to its JDTLS, Java file creation, build-command, code-action, DAP-adapter, and Spring foundations, it now has initial microservices process controls, test report/status commands, and Docker Compose actions. The repository is also isolated to profile-specific XDG directories.

The strongest evidence is configuration and implementation present in source.
Earlier checks observed JDTLS attachment and Maven/JUnit smoke tests, but native
Neovim/JDTLS test integration and the latest Spring DAP console change still
need end-to-end verification.

These additions are still partial integrations: service dependencies have basic ordering and health gating, while health history is in-memory. Test results are summarized from XML rather than managed as live test sessions, Docker support is Compose-focused, and `JavaDashboard` provides a refreshable snapshot rather than a live IDE-wide view. Runtime workflows remain environment-dependent and are not independently validated end to end.

## 2. Existing Project Architecture

The configuration uses Lazy.nvim to import AstroNvim v7 and the repository's `lua/plugins` specifications. Java behavior is separated into `lua/config/java/*.lua`, including the newer `services.lua`, `tests.lua`, and `infrastructure.lua` modules; plugin integration lives in `lua/plugins/java.lua`, `lua/plugins/java-dap.lua`, and related plugin files.

The architecture is modular enough for incremental Java IDE work. However, UI, process lifecycle, build execution, project detection, and command registration are coupled in a few places:

- Java commands are registered only from the `nvim-jdtls` plugin `config` function.
- Maven and Gradle share executable resolution and a finite-build output/diagnostic runner; Spring's long-running processes retain ToggleTerm.
- The standalone Spring controller remains single-process; the separate microservices module has a per-service terminal registry.
- Project-root logic is repeated and sometimes differs between modules.
- The service registry is manifest-based and separate from the Spring controller; there is no shared project/session/process model.
- Infrastructure commands are direct Compose actions rather than a generalized container manager.

The isolated profile is established by `NVIM_APPNAME=javim-nvim` and Lazy/JDTLS data paths. The installer follows `XDG_DATA_HOME`.

## 3. Repository Structure Analysis

| Area | Repository evidence | Assessment |
| --- | --- | --- |
| AstroNvim bootstrap | `init.lua`, `lua/lazy_setup.lua` | Standard AstroNvim v7 bootstrap with Lazy.nvim |
| Java plugin loading | `lua/plugins/java.lua` | Loads JDTLS and registers Java commands/keymaps |
| JDTLS startup | `ftplugin/java.lua` | Starts JDTLS only for Java filetype buffers |
| Java modules | `lua/config/java/*.lua` | Clear Java-specific module separation |
| Build integration | `maven.lua`, `gradle.lua`, `utils.lua` | Reusable terminal helper, separate build implementations |
| Spring integration | `spring.lua` | Single-run-process and DAP controller |
| File generation | `files.lua` | Direct filesystem generation |
| Code actions | `codegen.lua` | Title-filtered JDTLS code actions |
| DAP UI | `lua/plugins/java-dap.lua` | JDTLS bundles plus DAP UI listeners |
| Formatting | `lua/plugins/none-ls.lua` | google-java-format none-ls source |
| Neo-tree integration | `lua/plugins/neo-tree.lua` | Context menu creation mapping |
| Mason tooling | `lua/plugins/mason.lua` | Debug/test adapters and formatter ensure-installs |
| Disabled examples | `lua/plugins/user.lua` | Entire file returns `{}` until activated |

The repository is maintainable and has a first manifest-based multi-service workflow, but is not yet a full workspace or infrastructure manager.

## 4. Current Feature Implementation Matrix

| Feature | Current status | Evidence | Current limitation |
| --- | --- | --- | --- |
| AstroNvim v7 profile and Lazy plugin loading | IMPLEMENTED | `init.lua`, `lua/lazy_setup.lua`, `lua/plugins/` | No LazyVim or standalone-Neovim adapter |
| Java commands and keymaps | IMPLEMENTED | `lua/plugins/java.lua`, `commands.lua`, `keymaps.lua` | Registration is tied to loading `nvim-jdtls` |
| Profile/XDG isolation | IMPLEMENTED | README, installer, Neovim data/state paths | Requires consistent `NVIM_APPNAME=javim-nvim` use |
| Pinned JDTLS and checksum installer | IMPLEMENTED | `scripts/install-jdtls.sh`, `jdtls.lua` | Version/build/checksum updates are manual |
| JDTLS startup and per-project workspace | IMPLEMENTED | `ftplugin/java.lua`, `jdtls.lua` | Marker-based root selection; workspace cleanup is manual |
| Java runtime selection | PARTIAL | `JAVA_HOME` or `PATH` Java and JavaSE-25 default | No per-project JDK/toolchain discovery |
| JDTLS restart and status commands | PARTIAL | `JavaJdtlsRestart`, `JavaJdtlsStatus`, `jdtls.lua` | Manual only; restart not recently verified on a live server; no automatic recovery |
| JDTLS extension bundles | NOT VERIFIED (previous warning) | `jdtls.lua` discovers java-debug and java-test jars | Earlier local log reported duplicate ASM bundle; not freshly reproduced in this source-only review |
| Completion, import suggestions, signature help, diagnostics, semantic tokens | CONFIGURED (runtime unverified) | `jdtls.lua`, `astrolsp.lua` | Depends on an imported/attached JDTLS project; no current end-to-end test |
| Code lenses and navigation/refactoring via LSP | PARTIAL | JDTLS settings, AstroLSP and Neovim LSP APIs | Project-level behavior is not comprehensively verified |
| Organize imports and formatting | PARTIAL | `keymaps.lua`, none-ls google-java-format, AstroLSP | Formatting providers may overlap; runtime result is unverified |
| Maven/Gradle project-root detection | PARTIAL | `utils.lua`, build modules | Marker search can select a parent/monorepo root rather than intended module |
| Java class/interface/enum/record/annotation creation | PARTIAL | `files.lua`, `JavaCreate`, Neo-tree mapping | Standard Maven/Gradle source paths only; record templates are not checked against the project's Java target |
| JUnit test-file creation | PARTIAL | `files.lua` | JUnit Jupiter template only; no framework selection |
| Java identifier/package validation | PARTIAL | `files.lua` | ASCII-oriented validation rejects some valid Unicode identifiers |
| Duplicate Java-file protection | IMPLEMENTED | Exclusive `vim.uv.fs_open(..., "wx", ...)` | Filesystem write/close errors are reported; no multi-file transaction |
| Constructor/accessor/toString/equals/override/delegate/logger actions | PARTIAL | `codegen.lua`, `commands.lua` | JDTLS title-filtered code actions; availability depends on context/server version |
| Maven/Gradle finite-goal execution | PARTIAL | `maven.lua`, `gradle.lua`, `build.lua` | One finite build runs at a time; non-compiler failures are not structured |
| Wrapper/system executable resolution | IMPLEMENTED | `utils.lua` `find_executable()` | Uses executable wrapper then executable PATH fallback |
| Build output, cancellation, exit status, compiler quickfix | PARTIAL | `build.lua` | Common Java compiler formats are parsed; other failures remain text output |
| Maven/Gradle JDTLS reload | PARTIAL | `maven.lua`, `gradle.lua` | Invokes `JdtUpdateConfig`; does not confirm import completion |
| Maven/Gradle test execution and report explorer | PARTIAL | `tests.lua`, `JavaTestExplorer` | XML-report-backed; native JDTLS test discovery/debug is not verified |
| Workspace test execution | PARTIAL | `JavaMicroservicesTestAll`, `tests.lua` | Runs services sequentially; no service fixture startup/teardown |
| Spring run/debug/stop | PARTIAL | `spring.lua`, Maven/Gradle modules, `jdtls.lua` | Latest internal-console DAP path has not had a fresh end-to-end run |
| Spring controller and terminal visibility | IMPLEMENTED | `spring.lua`, `JavaSpringController`, `<C-q>` mappings | One standalone run terminal; panel is a snapshot, not live service manager |
| Standalone Spring restart and HTTP health | MISSING | No corresponding controller operation/probe | Managed microservice services have separate restart/health support |
| Managed service lifecycle, profiles, env/JVM args, logs, health | PARTIAL | `services.lua`, manifest commands | In-memory state; basic text log file; runtime workflows need project verification |
| DAP adapter setup and DAP UI | IMPLEMENTED | Mason ensure-install, `java-dap.lua` | Package installation and actual session behavior remain environment-dependent |
| Java breakpoints, stepping, continue, terminate, restart | PARTIAL | `keymaps.lua`, nvim-dap | Keymaps/configuration exist; no comprehensive live debugging test |
| Remote microservice DAP attach | PARTIAL | `services.lua`, `JavaMicroservicesDebug` | One configured service/session at a time; service must enable JDWP |
| Java workspace dashboard | PARTIAL | `dashboard.lua`, `JavaDashboard` | Manual refresh; snapshot, not continuously event-driven |
| Docker Compose controls/status | PARTIAL | `infrastructure.lua`, Compose commands | Compose-focused; no general container/image manager |
| Snacks startup dashboard override | MISSING (inactive) | `lua/plugins/user.lua` returns `{}` before plugin spec | Custom startup logo/dashboard is not loaded |

## 5. Java and JDTLS Audit

### Startup

`ftplugin/java.lua` delegates startup to `config.java.jdtls.start()`. That
module detects the project root, resolves Java, calculates a per-project
workspace, discovers bundles, validates the JDTLS launcher, and calls
`jdtls.start_or_attach`. AstroLSP disables the `jdtls` handler, so there is one
intended startup path.

### Bundles

The debug bundle is discovered from the Mason package path. Test bundles are discovered from the Mason `java-test` package and explicitly exclude the runner-with-dependencies and JaCoCo agent jars. A missing or malformed package is not handled with installation guidance inside Lua.
Previously reviewed local JDTLS logs reported a duplicate
`org.objectweb.asm` 9.10.1 bundle while loading extensions. The Java debug
adapter had still emitted launch events, but the test/extension bundle set
needs investigation if the warning persists.

### Runtime support

The only default JDTLS runtime is JavaSE-25, using `JAVA_HOME` or the executable derived JDK. The README documents manual addition of Java 21. That is a valid manual configuration path but not automatic per-project JDK selection or per-project toolchain detection.

### Capabilities

Completion, guesses, import suggestions, signature help, implementation/reference code lenses, diagnostics, and semantic-token settings are present. These features depend on JDTLS and are not end-to-end verified in this audit. Generic Neovim LSP actions provide definition, references, and rename once JDTLS attaches, but the repository has no explicit integration test or keymap audit for each operation.

### Error handling

Missing Java, invalid `JAVA_HOME`, missing JDTLS plugin, and a missing
non-executable launcher are reported by `config.java.jdtls`. Missing extension
jars do not currently receive equivalent targeted installation guidance.

## 6. Code Generation and Refactoring Audit

File creation is the most complete code-generation feature. It validates Java identifiers and package segments, prevents existing-file overwrite, creates missing package directories, infers source sets from standard Maven/Gradle paths, supports Neo-tree destinations, and opens created files.

Limitations include:

- Only standard `src/main/java` and `src/test/java` layouts are recognized.
- Custom source sets are not inferred.
- Test framework selection is absent.
- The JUnit template is JUnit Jupiter-specific.
- Package inference does not parse module declarations or build-file custom package conventions.
- Unicode identifier validation is simplistic.

File creation uses exclusive `wx` open, preventing a second process from
creating the same path; write/close failures are reported.

The code-generation commands are title-based JDTLS code-action filters. They
are meaningful integrations but do not prove a command works for every JDTLS
version/context. Extract variable, method, and constant call JDTLS APIs
directly. Logger generation is partially implemented as a context-dependent
JDTLS action filter.

## 7. Maven and Gradle Audit

Both build modules:

- detect the nearest project root,
- detect a project wrapper,
- fall back to a system executable,
- execute finite Maven/Gradle goals through an asynchronous floating output
  window; long-running Spring `run`/Gradle `bootRun` tasks use ToggleTerm,
- expose reload commands for JDTLS,
- expose clean, compile/test/package/install or tasks/build/test/clean operations.

`find_executable` checks whether the wrapper is executable, then resolves an
executable system fallback; it reports an error if neither is available. The
build runner records exit status and parses common Maven/Gradle Java compiler
diagnostics into quickfix. Other build failures remain visible in output but
are not normalized into structured diagnostics. Gradle task discovery remains
the generic `gradle tasks` command, not a parsed task index.

## 8. Spring Boot Audit

The Spring module has real process and DAP coordination:

- detects Maven or Gradle,
- runs Maven `spring-boot:run` or Gradle `bootRun`,
- tracks a ToggleTerm terminal job,
- blocks run/debug while another mode is active,
- sends Ctrl-C and a job-stop fallback,
- exposes terminal hide/show with `<C-q>` from the terminal and launch buffer,
- opens a floating controller,
- calls `dap.continue()` for the JDTLS launch picker,
- configures Java launch configurations to use the internal DAP console after
  integrated-terminal launch timeouts were observed,
- closes/opens DAP UI through plugin listeners.

Limitations:

- process state is global and single-instance,
- stop requests an interrupt and uses a delayed force-stop fallback; it does
  not await a confirmed exit,
- the standalone controller has no restart action or HTTP health probe,
- logs are exposed through ToggleTerm, without structured search/filter,
- no main-class scanning is implemented; it delegates discovery to DAP/JDTLS,
- standalone run configuration does not model per-service ports or
  environment variables; the separate microservices manifest supports
  profiles, environment variables, JVM arguments, health URLs, and debug ports,
- the controller is a snapshot-style action panel, not a live dashboard,
- multiple Spring applications cannot be started independently.

Previously reviewed local logs recorded integrated-terminal launch timeouts,
along with a successful terminal launch in an earlier attempt. The current
`internalConsole` override was syntax- and mock-checked but has not yet been
verified by a fresh end-to-end Spring debug session. JDTLS test integration
remains unverified.

## 9. Debugging and Testing Audit

DAP UI, Mason adapter packages, JDTLS debug/test bundle discovery, breakpoint controls, stepping controls, and test keymaps are present.

The configuration is stronger than a pure install guide, but it does not
establish end-to-end debugging or testing. `JavaTestExplorer` summarizes
Surefire/Failsafe/Gradle XML reports and supports targeted reruns; it is not
live test discovery. Test class/method APIs depend on JDTLS test bundles and
project recognition. DAP launch depends on JDTLS and the Java launch provider.

Missing or weak areas include:

- no live JDTLS-backed test discovery or watch mode,
- no live per-test result tree from the Java test adapter,
- no Spring profile/port selection in the standalone controller,
- no verified DAP attach workflow,
- no session restart state beyond the generic DAP restart command.

## 10. Microservices Capability Audit

This is the current source-status matrix, not the original audit baseline.
“PARTIAL” means a useful subset exists; declared manifest metadata is not
automatic discovery or source analysis.

| Capability | Current status | Evidence | Current limitation |
| --- | --- | --- | --- |
| Service/workspace detection | PARTIAL | `services.lua` reads a manifest or scans immediate child directories for Spring Maven/Gradle projects | No recursive module scan; heuristic may miss nonstandard layouts |
| Workspace management | PARTIAL | One manifest-backed workspace, reload command, project-root snapshot | No multi-workspace manager or coordinated workspace switching |
| Live Eureka/Consul/Kubernetes discovery | MISSING | `discovery`/`registry` fields are accepted as metadata | No provider client, registration, lookup, or subscription |
| Service dependency management | PARTIAL | `dependsOn`, topological start, reverse-order stop, unknown/cycle checks | Services already started remain running if a later service fails |
| Dependency/communication graph | PARTIAL | Dashboard renders declared `dependsOn`, `callsServices`, external edges | No graph engine or source-derived communication analysis |
| Independent service execution | IMPLEMENTED | Per-service process/terminal registry in `services.lua` | Source implementation exists; real multi-service runtime was not exercised in this review |
| Start/stop/restart one or all | IMPLEMENTED | `JavaMicroservicesStart*`, `Stop*`, `Restart*`; dependency-aware sequencing | Interrupt then force-stop; failed startup does not roll back previously started dependencies |
| Service-specific terminals | IMPLEMENTED | ToggleTerm terminal keyed by service name, with terminal toggle command | Runtime behavior depends on ToggleTerm and service process |
| Service-specific logs | PARTIAL | Output is appended with `tee` to per-service log files; `JavaMicroservicesLogs` opens the file | Plain text, no rotation/tail/filter UI or structured log parsing |
| Health monitoring | PARTIAL | `healthUrl` polling with `curl`, thresholds, startup wait, in-memory transitions | Without URL, “Running” means process alive; history is session-only |
| External dependency gates | PARTIAL | TCP host/port checks and HTTP URL checks before start | Checks reachability only, not service-level readiness semantics |
| Port conflict detection | PARTIAL | Checks explicitly configured ports against Linux `/proc/net/tcp*` | Linux-specific, best-effort, and subject to race after check |
| Environment variables/profiles/JVM args | PARTIAL | Manifest `env`, `profiles`, `jvmArgs`; per-service launch environment | No secrets manager; profile selection/state is not persisted |
| Per-service configuration | PARTIAL | Manifest supports path, build, command, port, health, profile, logs, debug | No schema/version migration or project configuration UI beyond the controller |
| Shared configuration / Config Server | MISSING | No client or provider integration | No Config Server discovery or configuration synchronization |
| API Gateway awareness | PARTIAL | `role`/`gateway` manifest metadata | No gateway detection, route parsing, or traffic view |
| Docker CLI integration | PARTIAL | Docker availability and Compose commands in `infrastructure.lua` | No general container/image manager |
| Docker Compose support | PARTIAL | Compose v1/v2 detection; up/down/restart/ps/logs/pull; status snapshot | Filename detection only; not a full Compose model/parser |
| Database-per-service inventory | PARTIAL | Compose file text scan recognizes common database names | Heuristic only; no datasource-to-service mapping |
| Kafka/RabbitMQ/Redis awareness | PARTIAL | Generic Compose commands can manage declared containers; status scan recognizes names | No specialized broker lifecycle, topic/queue, or health integration |
| Inter-service communication awareness | PARTIAL | Manifest `callsServices` and `discovery` metadata | No Java client/URL/discovery parser |
| Remote/distributed debugging | PARTIAL | Configured JDWP attach per service via `JavaMicroservicesDebug` | One DAP session at a time; no coordinated multi-service launch/session UI |
| Multi-service test execution | PARTIAL | `JavaMicroservicesTestAll` runs each service test goal sequentially | No automatic service fixture startup/teardown; report discovery remains XML-based |
| Service dependency visualization | PARTIAL | Text graph in `JavaDashboard` | Displays only declared edges; no interactive graph or inferred dependencies |
| Service status dashboard | PARTIAL | Microservices controller and refreshable `JavaDashboard` | Health polling updates the controller while open; the workspace dashboard is manually refreshed and there is no unified event-driven view |

The standalone Spring controller remains single-process; the separate
microservices controller supplies the per-service registry. These are distinct
workflows, not one shared process/session model.

## 11. Docker and Infrastructure Audit

| Capability | Current status | Evidence | Current limitation |
| --- | --- | --- | --- |
| Docker availability | IMPLEMENTED | `docker` executable check in `infrastructure.lua` | Reports availability; does not manage arbitrary Docker resources |
| Compose CLI/file detection | PARTIAL | Detects Compose v1/v2 and four conventional filenames at project root | No recursive file search or Compose configuration parser |
| Compose lifecycle | PARTIAL | Up, down, restart, status, logs, and pull commands | Delegates to Compose in ToggleTerm; no individual container controls |
| Container status | PARTIAL | `compose ps --format json` parsed into a snapshot | CLI output/version dependent; manual refresh and no history |
| Compose logs | PARTIAL | `compose logs --tail=500 --follow` | Interactive terminal output only; no query/filter/export layer |
| Image management | PARTIAL | Compose image pull | No image listing, build, prune, or per-image operations |
| Database/Redis/Kafka/RabbitMQ awareness | PARTIAL | Heuristic text scan of Compose file; generic Compose commands can manage declared services | No service mapping, specialized controls, or broker/database health model |
| `.env` and Compose environment | PARTIAL | Native Compose commands honor Compose's own environment behavior | IDE does not inspect/edit environment configuration or manage secrets |
| Infrastructure dashboard | PARTIAL | Compose status appears in `JavaDashboard` and `JavaDockerStatus` | Snapshot only; not a generalized infrastructure manager |

## 12. Dashboard and UI Audit

`JavaDashboard` provides a refreshable workspace snapshot of JDTLS/DAP,
build/test reports, microservice state, and Docker Compose status. It is not a
live event-driven dashboard. AstroNvim also provides ordinary editor UI and a
floating Spring Boot controller. Separately, the Snacks startup-dashboard
override in `lua/plugins/user.lua` remains inactive because the file begins
with `if true then return {} end`.

Existing UI components:

- one floating Spring controller,
- one floating build/run terminal,
- DAP UI,
- Neo-tree,
- ToggleTerm,
- standard AstroNvim status/tab UI.

Remaining gaps include automatic runtime selection, live process updates, and
source-derived service relationships. The UI combines independent floats and
commands with the refreshable workspace snapshot; it is not a fully cohesive
or continuously updated IDE surface.

## 13. Compatibility and Isolation Audit

### AstroNvim/Neovim

The setup targets AstroNvim v7 and Neovim 0.12.7. The README reports smoke-testing on 0.12.7. Lua syntax passed, but a live Neovim/plugin startup was not safe to execute for this audit because it could create plugin state or install dependencies.
That statement describes the original 2026-12-08 audit. The 2026-12-09
comparison reviewed existing JDTLS/DAP logs and ran headless tests, but did not
start another live Spring application.

### JDK

JDTLS is pinned and launched with JDK 25, while README documents manually adding JDK 21. Automatic project-specific runtime selection is not implemented. Build target remains the project's Maven/Gradle responsibility.

### Maven/Gradle

Both build files and wrappers are recognized for root detection. Maven and
Gradle commands operate on the selected project root; multi-module task
selection and richer Gradle task discovery remain limited.

### Isolation

The app name changes Lazy, Mason, state, cache, JDTLS workspace, and XDG-derived profile directories. Java projects themselves remain outside the profile. The JDTLS workspace includes project basename plus SHA-256 prefix.

### Portability

- AstroNvim: adaptation would require replacing Astro-specific plugin specs and keymap APIs, but Java modules are mostly Neovim/Lua APIs.
- LazyVim: moderate adaptation because plugin loading and keymap conventions differ.
- Standalone Neovim: moderate to high adaptation; AstroNvim-specific format, Lazy specs, UI, and helper APIs must be replaced or isolated.

No adapter or compatibility shim exists.

## 14. README Accuracy Audit

### Accurate documentation

- XDG profile isolation and app-name usage.
- JDTLS pinning/checksum installation.
- ASTROLSP JDTLS handler disable and ftplugin startup path.
- Java file and JUnit creation command names.
- Maven/Gradle commands, executable-wrapper preference, and system fallback.
- Spring controller and terminal commands.
- Debug and test keymaps.
- Mason package list and standalone JDTLS installation.
- Workspace dashboard JDTLS/DAP status and internal-console behavior.

### Incomplete documentation

- JDTLS runtime support: manual JDK 21 configuration is documented, but automatic project-specific JDK selection is not.
- DAP/test status is clearly marked unverified.
- Spring debug now documents the internal-console behavior and its stdin
  limitation; the updated launch path still needs end-to-end verification.
- Spring terminal toggle documentation matches the terminal and launch-buffer
  `<C-q>` mappings.
- Format-on-save may involve both none-ls and JDTLS formatter capabilities.

### Outdated or overstated documentation

- README's claim that "Java code generation and suggestions ... are working" is stronger than end-to-end evidence for all code actions.
- The introductory "configured commands are working" claim is not evidence
  that every command works under every build layout.

### Features documented but missing or weak

- Standalone Spring application restart and HTTP health status: missing.
- Standalone Spring controller logs: ToggleTerm output only; managed services have per-service plain-text logs.
- Gradle task discovery beyond a generic `tasks` command: missing.
- Automatic JDTLS crash recovery is missing; manual restart/status commands exist.
- Logger generation is a context-dependent JDTLS code-action filter.
- Microservice and Docker Compose workflows are present but partial.
- The workspace dashboard is a refreshable snapshot, not live monitoring.

### Implemented features covered by the current README

- Java test command keymaps are documented.
- Neo-tree Java creation mapping is documented.
- Extract variable/method/constant keymaps are documented.
- DAP UI open/close behavior is partially documented.
- The workspace dashboard, test explorer, Compose controls, build output
  window, and project-level status summaries are documented.

## 15. Current Bugs and Risks

This list reflects the source review on 2026-12-09. Runtime observations from
earlier local logs are identified as such and were not reproduced during this
source-only pass.

| Priority | Bug/Risk | Evidence | Impact |
| --- | --- | --- | --- |
| P1 | Updated Spring DAP console behavior is not end-to-end verified | `internalConsole` override exists; no fresh Spring debug session was run in this review | Workaround for terminal launch timeouts needs runtime confirmation |
| P2 | Previous local JDTLS log reported duplicate ASM extension bundle | Earlier log showed duplicate `org.objectweb.asm` 9.10.1 while loading `java-test`; not reproduced during this source review | Investigate if the warning persists; JUnit extension behavior may be affected |
| P1 | Java/JUnit/DAP workflows are not all verified in a real project | Source/configuration exists; previous smoke tests cover only selected paths | Runtime-specific failures may remain |
| P2 | Non-compiler build failures are not normalized into structured results | `lua/config/java/build.lua` | Compiler source diagnostics are parsed; other failures remain output/exit status |
| P1 | Automatic JDTLS crash recovery is not implemented | Manual `JavaJdtlsRestart` and `JavaJdtlsStatus` commands exist; no crash-recovery monitor | A crashed/stale client may require manual restart |
| P1 | Spring stop is an interrupt/fallback race | `spring.lua` sends Ctrl-C and force-stops after 1.5 seconds | It may leave descendants or stale job state in shells/process managers |
| P1 | Standalone Spring controller state is global and single-process | `lua/config/java/spring.lua` `spring_terminal` | The separate microservices registry can manage multiple services, but Spring controller remains single-app |
| P1 | Formatting sources may compete | none-ls google-java-format plus JDTLS/AstroLSP format capabilities | Cursor/save formatting can be inconsistent |
| P1 | JDTLS runtime support is fixed manually | One default JavaSE-25 runtime; no project toolchain discovery | Java 21/other projects require manual file changes |
| P2 | Project root detection can choose monorepo `.git` or nearest marker | `.git` is a marker, and Maven/Gradle modules are not explicit | Maven/Gradle may run in an unintended module/root |
| P2 | Code-action matching relies on action title text | `codegen.lua` title filters | Different JDTLS action titles can hide valid actions |
| P2 | Reload does not prove project import succeeded | Maven/Gradle reload only runs `JdtUpdateConfig` | Users receive no reload completion or failure result |
| P2 | Managed-service history/log workflow is basic | `lua/config/java/services.lua` | Health history is in-memory; logs are plain text without rotation or structured filtering |
| P2 | Snacks startup-dashboard override is disabled | `lua/plugins/user.lua` starts with `if true then return {} end`; `JavaDashboard` is separate and active | The custom startup logo/header is not loaded |
| P2 | Neo-tree creation mapping may operate on stale or renamed nodes | Uses `state.tree:get_node()` and node.path | Destination behavior needs runtime verification |
| P3 | No Unicode identifier support | Lua identifier validation uses ASCII patterns | Valid Java identifiers outside the simple ASCII set may be rejected |

## 16. Current Remaining Gaps and Verification

| Status | Item | Current state |
| --- | --- | --- |
| MISSING | Automatic JDTLS crash recovery | Manual restart/status commands exist; no recovery monitor |
| MISSING | Per-project JDK/toolchain selection | JDTLS defaults to the configured JavaSE-25 runtime |
| MISSING | Live service discovery | Eureka/Consul/Kubernetes fields are metadata only |
| MISSING | Source-derived service communication graph | Only manifest-declared edges are displayed |
| MISSING | Standalone Spring restart/HTTP health controls | Separate microservices controller has per-service lifecycle and health |
| MISSING | Coordinated multi-service debugging | Remote attach supports one configured service/session at a time |
| MISSING | Service fixtures for workspace tests | Tests run sequentially but do not start/stop dependencies |
| MISSING | General Docker/container/image management | Current integration is Compose-focused |
| PARTIAL | Service discovery/project scanning | Manifest support and immediate-child Spring project heuristic; no recursive scan |
| PARTIAL | Build/module support | Maven/Gradle goals work at selected root; no parsed Gradle task index or rich module selector |
| PARTIAL | Health and logs | Health history is in-memory; logs are plain text without rotation/structured filters |
| PARTIAL | Test integration | XML report explorer exists; live JDTLS discovery/watch and native test-debug remain limited |
| PARTIAL | Infrastructure/service UI | Refreshable snapshots and Compose status; not a unified live workspace view |
| NOT VERIFIED | Spring DAP `internalConsole` path | Configured and focused-checked, but no fresh end-to-end Spring debug session |
| NOT VERIFIED | JDTLS Java test bundle behavior | Previous local logs reported duplicate ASM; warning was not reproduced during this source pass |
| NOT VERIFIED | Full managed-service/Compose runtime | Source paths exist; real project services/containers were not started for this review |
| MISSING | LazyVim/standalone-Neovim adapters | Configuration remains AstroNvim-specific |

## 17. Original Architecture Improvement Recommendations (Historical)

These recommendations were drafted against the original audit baseline and
are retained for context. Several have since been implemented or partially
implemented; use the current gaps in Section 16 and the next actions in
Section 19 as the current follow-up list.

1. Centralize project detection and build-system identity in `lua/config/java/utils.lua`.
   - Add a project descriptor containing root, build tool, wrapper, modules, Java target, and source roots.

2. Generalize process management.
   - Replace `spring_terminal` with a process registry keyed by project and service.
   - Track job ID, terminal, PID, start time, state, and stop reason.
   - Add lifecycle callbacks for exit and output.

3. Add JDTLS lifecycle and status.
   - Expose attach, restart, stop, workspace, runtime, and bundle status.
   - Validate launcher/bundle directories with notifications.

4. Normalize build execution.
   - Add wrapper executable checks, system executable checks, working directories, structured output callbacks, and cancellation.

5. Add a service manifest only after process management is robust.
   - Recommended files:
     - `lua/config/java/workspace.lua`
     - `lua/config/java/service.lua`
     - `lua/config/java/process.lua`
     - `lua/config/java/health.lua`
     - `lua/config/java/docker.lua`
     - `lua/config/java/dashboard.lua`

6. Add a status provider abstraction.
   - Each provider should report process, DAP, JDTLS, build, health, and Docker status.

No full rewrite is recommended. Existing modules can be extended and composited around a shared project/process model.

## 18. Original Prioritized Implementation Roadmap (Historical)

This roadmap was written against the original audit. Service process controls,
test report/status commands, and Docker Compose actions from Phases 3–5 have
since been added in partial form; remaining gaps are described in the
post-audit update.

### Phase 1: Fix existing broken functionality

- Fix wrapper executable detection and fallback.
  - Why: Maven/Gradle commands can fail unpredictably.
  - Extend: `utils.lua`, `maven.lua`, `gradle.lua`.
  - New modules: none.
  - Dependencies: none.
  - Complexity: Low.

- Add JDTLS restart and bundle/launcher validation.
  - Why: core language support needs recoverability.
  - Extend: `ftplugin/java.lua`, Java commands/keymaps.
  - New modules: `lifecycle.lua`.
  - Dependencies: nvim-jdtls, JDTLS.
  - Complexity: Medium.

- Make Spring stop deterministic.
  - Why: run state must remain trustworthy.
  - Extend: `spring.lua`.
  - New modules: `process.lua`.
  - Dependencies: ToggleTerm, DAP.
  - Complexity: Medium.

- Verify real JDTLS, JUnit, DAP, and Spring debug flows.
  - Why: documentation and keymaps must be backed by runtime evidence.
  - Extend: README verification status and smoke-test scripts.
  - New modules: optional test harness.
  - Dependencies: temporary projects only.
  - Complexity: Medium.

### Phase 2: Strengthen Java IDE experience

- Add per-project JDK/toolchain detection and runtime selection.
  - Why: supports Java 21/25 projects reliably.
  - Extend: `ftplugin/java.lua`.
  - New modules: `runtime.lua`.
  - Dependencies: none.
  - Complexity: Medium.

- Add test result UI and richer JDTLS status.
  - Why: test/diagnostic feedback should be structural.
  - Extend: keymaps and DAP test integration.
  - Dependencies: java-test, DAP UI.
  - Complexity: Medium.

- Improve format-source consistency.
  - Why: prevent conflicting formatter behavior.
  - Extend: `astrolsp.lua`, `none-ls.lua`.
  - Dependencies: google-java-format.
  - Complexity: Low.

- Add Maven/Gradle multi-module support and build result parsing.
  - Why: monorepos need a reliable module/root model.
  - Extend: build modules and utils.
  - New modules: `project.lua`.
  - Complexity: High.

### Phase 3: Improve Spring Boot development

- Add restart, confirmed stop, health checks, log capture, and main-class discovery.
  - Why: Spring support should be operationally reliable.
  - Extend: `spring.lua`.
  - New modules: `process.lua`, `health.lua`.
  - Dependencies: HTTP client/library or Neovim system tools.
  - Complexity: Medium.

- Add Spring profiles/environment variables and ports.
  - Why: local run behavior needs explicit configuration.
  - Extend: Spring controller and run commands.
  - New modules: `profiles.lua`.
  - Complexity: Medium.

### Phase 4: Add microservices management

- Add workspace and service manifest schemas.
  - Why: orchestration requires explicit service identity.
  - Existing files: `utils.lua`, `spring.lua`.
  - New modules: `workspace.lua`, `service.lua`.
  - Dependencies: YAML/TOML/JSON parser available in Neovim Lua.
  - Complexity: High.

- Add service-specific process registry and batch lifecycle operations.
  - Why: independent start/stop/restart is mandatory.
  - Extend: Spring controller.
  - New modules: `process.lua`, `orchestrator.lua`.
  - Complexity: High.

- Add dependency graph and status/health providers.
  - Why: operators need relationship and runtime visibility.
  - New modules: `dependency_graph.lua`, `health.lua`, `status.lua`.
  - Dependencies: graph rendering library or Neovim UI.
  - Complexity: High.

### Phase 5: Add Docker and infrastructure management

- Add Docker/Compose command abstraction and parser.
  - Existing files: build utility patterns.
  - New modules: `docker.lua`, `compose.lua`, `infrastructure.lua`.
  - Dependencies: Docker CLI and Compose plugin.
  - Complexity: High.

- Add Redis/Kafka/RabbitMQ/database awareness as optional Compose services.
  - Why: infrastructure should be modeled, not inferred from host installation.
  - Complexity: Medium to High.

### Phase 6: Improve dashboard and overall UX

- Replace independent floats with a status-provider dashboard.
  - Existing files: `spring.lua`, DAP UI, AstroUI.
  - New modules: `dashboard.lua`, `status.lua`.
  - Dependencies: optional UI framework.
  - Complexity: Medium.

- Add keymap help grouping and conflict detection.
  - Why: Java key prefixes should be discoverable and consistent.
  - Extend: `keymaps.lua`.
  - Complexity: Low.

### Phase 7: Improve compatibility and documentation

- Extract AstroNvim dependencies behind compatibility adapters.
  - Existing files: plugin specs and keymap modules.
  - New modules: `adapters/astronvim.lua`, `adapters/lazyvim.lua`, `adapters/standalone.lua`.
  - Dependencies: distribution-specific APIs.
  - Complexity: High.

- Keep README verification claims synchronized with smoke-test evidence.
  - Existing file: `README.md`.
  - Complexity: Low.

## Post-Audit Implementation Update

The following implementation was added after the original audit:

- Spring service manifest support now includes profiles, JVM arguments,
  environment variables, health URLs, and log files.
- A manifest-based service process registry provides per-service start, stop,
  restart, terminal, profile, and log operations. Health checks use `curl`
  probes with periodic monitoring and configurable intervals/timeouts.
- Java test commands now run Maven/Gradle test goals and read Surefire,
  Failsafe, or Gradle XML report summaries.
- Test/DAP status reports JDTLS attachment and active DAP sessions.
- Docker Compose v1/v2 commands now provide availability status, up, down,
  restart, process, log, and image-pull operations. Compose text scanning
  heuristically identifies PostgreSQL, MySQL, MongoDB, Redis, Kafka, and
  RabbitMQ references; it does not inspect container internals.
- The wrapper helper now checks wrapper executability and resolves an
  executable system fallback.
- JDTLS startup configuration now lives in `lua/config/java/jdtls.lua`;
  restart force-stops the workspace client and schedules reattachment for its
  Java buffers. Status reports the current client, root, pinned version, and
  workspace.
- Maven, Gradle, test, and service run paths now notify when neither an
  executable wrapper nor a system build command is available.
- A follow-up check found and fixed an integration defect that had nested the
  per-service restart/profile/log functions inside the stop handler. These
  functions are now exported at module scope.
- `dependsOn` now drives topological startup. Dependents wait for configured
  health URLs; unknown services and dependency cycles block startup. Stop-all
  uses reverse dependency order, and stopping a dependency individually is
  blocked while an active dependent still relies on it.
- Health URLs are polled periodically while managed services run. The interval
  and startup timeout are configurable per service and default to five and
  sixty seconds respectively.
- Finite Maven/Gradle goals and `JavaTestRunAll` now use an asynchronous output
  window. Common Maven and Gradle Java compiler diagnostics are parsed into
  quickfix entries, the process exit code is reported, and failing builds with
  source diagnostics open quickfix automatically. `JavaBuildOutput` reopens
  the latest log. Spring Boot's long-running `spring-boot:run`/`bootRun` paths
  remain on ToggleTerm to preserve process tracking and stop controls.
- `JavaTestExplorer` reads the latest Surefire/Failsafe or Gradle XML reports,
  displays test outcomes, and reruns a selected method or class. A workspace
  test command runs each manifest service's test goal sequentially and stops
  after a failure. This is report-backed rather than live JDTLS test discovery.
- `JavaDashboard` combines JDTLS/DAP, build/test reports, microservice state,
  health history, declared dependency/communication edges, and Docker Compose
  container status. Compose `ps --format json` output is parsed when supported.
- Microservice manifests can declare TCP/HTTP external dependencies, optional
  port checks, health failure thresholds, gateway/communication metadata, and a
  remote Java debug port. Health transitions are kept in-memory and unhealthy
  transitions alert; DAP attach remains one service/session at a time.
- `JavaGenerateLogger` now filters the JDTLS code-action list for logger actions.

These additions are implementation evidence, not proof of complete runtime
execution. A temporary offline Maven compiler-error fixture verified captured
output, exit status, and quickfix diagnostics; controlled Maven and Gradle
output also exercised both diagnostic formats. No Gradle executable is
available here, so real Gradle project behavior remains unverified. Test
explorer parsing, targeted selectors, sequential service test orchestration,
dashboard rendering, Compose JSON parsing, external TCP readiness, port
conflict detection, health thresholds, and DAP attach configuration were
checked with temporary fixtures or mocks. No services or containers were
started for those checks. Real Spring processes, JUnit runs, DAP sessions,
Docker, and Compose still require environment-specific verification. Services
without a health URL are treated as ready once their process is running. A
startup health timeout leaves already-started services running. Registry
metadata is displayed but there is no live Eureka/Consul discovery; health
history is in-memory only, Compose file detection remains heuristic, and the
test explorer is not live JDTLS discovery.

### Current status of additions

| Feature | Current status | Evidence | Remaining limitation |
| --- | --- | --- | --- |
| JDTLS status and restart | PARTIAL | `lua/config/java/jdtls.lua`, `JavaJdtlsStatus`, `JavaJdtlsRestart`, project dashboard | Root-scoped dashboard status and DAP override propagation pass focused checks; live restart remains unverified |
| Maven/Gradle build execution | PARTIAL | `lua/config/java/build.lua`, Maven/Gradle/test modules | Common Java compiler diagnostics populate quickfix; other plugin/dependency errors remain in captured output |
| Per-service start/stop/restart and terminal/log controls | PARTIAL | `lua/config/java/services.lua`, `lua/config/java/commands.lua` | Dependency ordering exists; process termination uses interrupt then force-stop; no runtime app test in this update |
| Dependency-aware startup/shutdown | PARTIAL | `topological_order()`, external dependency probes, `M.start()`, `M.stop_all()` in `services.lua` | External checks support TCP endpoints or HTTP URLs; no provider-backed infrastructure lifecycle |
| Spring profile/environment/JVM options | PARTIAL | Service manifest fields and start command in `services.lua` | Manifest is not a secrets store; profile changes restart the process; shell/runtime behavior needs project testing |
| Health checks and history | PARTIAL | `probe_health()`, `healthFailureThreshold`, `M.status_snapshot()` in `services.lua` | History is in-memory; URL health checks need curl; port checks are Linux `/proc` based and best-effort |
| Maven/Gradle test explorer | PARTIAL | `JavaTestExplorer`, XML report parser and targeted selectors in `tests.lua` | Reads generated XML; no live discovery, test watch mode, or IDE-native per-test debug |
| Multi-service test execution | PARTIAL | `JavaMicroservicesTestAll`, sequential runner in `tests.lua` | Sequential build goals only; no service startup/teardown fixture orchestration |
| JDTLS/DAP status | PARTIAL | `tests.lua` `M.status()`, `dashboard.lua` | Test status checks the current buffer; workspace dashboard matches JDTLS by project root; neither proves a successful launch |
| Spring Java DAP launch | PARTIAL | `jdtls.lua` DAP config override and `spring.lua` | Uses `internalConsole` after logged terminal timeouts; the changed path needs an end-to-end rerun |
| Spring terminal shortcut | IMPLEMENTED | `spring.lua` source/terminal buffer mappings | Mock-checked hide/show and exit cleanup; live application behavior remains environment-dependent |
| JDTLS extension bundle load | NOT VERIFIED (previous warning) | `jdtls.lua` bundle discovery and Mason `java-test` package | Earlier local log reported duplicate ASM 9.10.1; not freshly reproduced |
| Remote microservice debug attach | PARTIAL | `JavaMicroservicesDebug`, manifest `debugHost`/`debugPort` | Requires user-configured JDWP on each service; one active DAP session; no coordinated multi-session debugging |
| Workspace dashboard and graph | PARTIAL | `lua/config/java/dashboard.lua`, service manifest metadata | Declared edges only; no source-code call analysis or live registry discovery |
| Docker Compose status | PARTIAL | `infrastructure.lua` `status_snapshot()` and dashboard | Runtime JSON format is CLI-version dependent; Compose file detection remains heuristic |
| Logger generation | PARTIAL | `JavaGenerateLogger`, `lua/config/java/codegen.lua` | JDTLS action is context-dependent and not independently verified |

## 19. Overall Project Assessment

### Scoring

The first score below is the original pre-implementation baseline. The
follow-up estimate is a provisional evidence-based adjustment for the added
code; it does not award full credit for unverified runtime behavior. The score
was not recalculated during the 2026-12-09 comparison and should not be read as
a current quantitative score.

Area | Weight | Evidence-adjusted score
| --- | ---: | ---: |
Core architecture | 10% | 8/10
Java and JDTLS | 20% | 15/20
Code generation and refactoring | 10% | 7/10
Maven, Gradle and Spring Boot | 15% | 11/15
Debugging and testing | 10% | 7/10
Microservices | 20% | 12/20
Docker and infrastructure | 5% | 4/5
Dashboard and UX | 5% | 4/5
Compatibility and documentation | 5% | 3/5
| **Follow-up estimated implementation coverage** | **100%** | **71/100** |

The original **47/100** score reflects the repository before the added
microservices, test/DAP status, and Compose workflows. The follow-up estimate
is **71/100** after adding report-backed test selection, workspace status,
external dependency checks, and Compose container status; it remains
provisional and does not imply runtime verification or production readiness.
Documentation-only features receive no full credit.

### Strengths

- isolated AstroNvim profile,
- pinned JDTLS and checksum installer,
- one intended JDTLS startup path,
- separate JDTLS workspaces,
- usable Java file generation,
- JDTLS code-action integration,
- Maven/Gradle and Spring command structure,
- manifest-based multi-service process controls,
- report-backed test selection and sequential workspace test runs,
- microservice health alerts, remote attach configuration, and Compose status,
- clear repository organization.

### Weaknesses

- runtime verification is incomplete,
- non-compiler build failures are not normalized into structured diagnostics,
- JDTLS restart now exists but remains unverified against a running server,
- service discovery is metadata-only; no live Eureka/Consul provider or coordinated multi-service DAP sessions,
- test discovery is report-backed rather than live, and workspace tests do not start/stop service fixtures,
- project/runtime automation is limited,
- no full container manager, persistent health history, or source-derived call graph,
- documentation has more confidence than runtime evidence for a few areas.

## Terminal Summary

- **Original pre-implementation baseline (2026-12-08): 47/100**
- **Previous follow-up estimate: 71/100 (provisional; not recalculated in the 2026-12-09 review)**
- **Previous microservices estimate: 12/20 (partial; not independently re-scored in the 2026-12-09 comparison)**
- **Current workflow statuses:** test explorer/workspace runs, dashboard/Compose status, and remote service attach — PARTIAL.

### Next actions

1. Investigate the duplicate ASM bundle reported during JDTLS extension loading.
2. Verify the `internalConsole` Spring DAP launch and JDTLS restart against a real project.
3. Verify JUnit test integration, managed-service lifecycle, and Compose commands end to end.
4. Verify compiler diagnostics and captured output against representative Maven and Gradle projects.
5. Consider live Eureka/Consul discovery, source-derived service-call analysis, multi-session debugging, service test fixtures, and persistent health history.
