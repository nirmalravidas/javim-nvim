# Java IDE Audit Report

Audit date: 2026-12-08

Repository state inspected: commit `fe532f24a332c5f86d781cb34d3c0f53a`, branch `main`

The original audit was read-only; the report was subsequently updated after
microservices, test/DAP status, and Docker Compose features were implemented.
The implementation update did not install dependencies or start services.
Read-only Lua syntax and command-registration checks passed.

## 1. Executive Summary

The project is a focused, modular AstroNvim Java profile rather than a complete Java IDE. In addition to its JDTLS, Java file creation, build-command, code-action, DAP-adapter, and Spring foundations, it now has initial microservices process controls, test report/status commands, and Docker Compose actions. The repository is also isolated to profile-specific XDG directories.

The strongest evidence is configuration and implementation present in source. Several user-facing claims remain runtime-dependent and are conservatively marked `NOT VERIFIED`, especially JDTLS attachment in a real project, JUnit integration, DAP execution, and real Spring Boot debugging.

These additions are still partial integrations: service dependencies now have basic ordering and health gating, while health monitoring has no history or alert thresholds. Test results are summarized from XML rather than managed as live test sessions, Docker support is Compose-focused, and no cohesive IDE-wide dashboard exists. Runtime workflows remain environment-dependent and are not independently validated by this follow-up.

## 2. Existing Project Architecture

The configuration uses Lazy.nvim to import AstroNvim v7 and the repository's `lua/plugins` specifications. Java behavior is separated into `lua/config/java/*.lua`, including the newer `services.lua`, `tests.lua`, and `infrastructure.lua` modules; plugin integration lives in `lua/plugins/java.lua`, `lua/plugins/java-dap.lua`, and related plugin files.

The architecture is modular enough for incremental Java IDE work. However, UI, process lifecycle, build execution, project detection, and command registration are coupled in a few places:

- Java commands are registered only from the `nvim-jdtls` plugin `config` function.
- Maven and Gradle share executable resolution and a finite-build output/diagnostic runner; Spring's long-running processes retain ToggleTerm.
- The standalone Spring controller remains single-process; the separate microservices module has a per-service terminal registry.
- Project-root logic is repeated and sometimes differs between modules.
- The service registry is manifest-based and separate from the Spring controller; there is no shared project/session/process model.
- Infrastructure commands are direct Compose actions rather than a generalized container manager.

The isolated profile is established by `NVIM_APPNAME=java-development-nvim` and Lazy/JDTLS data paths. The installer follows `XDG_DATA_HOME`.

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

## 4. Feature Implementation Matrix

The matrix below records the original audit findings before the follow-up
implementation. See the post-audit update for current status of the newly added
features and corrections.

| Feature | Status | Evidence / File | Limitation | Priority |
| --- | --- | --- | --- | --- |
| AstroNvim v7 + Lazy profile | FULLY IMPLEMENTED | `init.lua`, `lua/lazy_setup.lua` | No standalone/LazyVim adapter | P3 |
| Java plugin/command/keymap loading | FULLY IMPLEMENTED | `lua/plugins/java.lua`, `lua/config/java/commands.lua`, `keymaps.lua` | Loading is tied to the nvim-jdtls plugin configuration | P2 |
| Profile isolation | FULLY IMPLEMENTED | README, Neovim `stdpath()` and XDG behavior | Isolation depends on consistent `NVIM_APPNAME` usage | P2 |
| XDG data handling | FULLY IMPLEMENTED | `scripts/install-jdtls.sh`, `ftplugin/java.lua` | JDTLS workspace paths are version/project scoped | P3 |
| JDTLS pin and checksum installer | FULLY IMPLEMENTED | `scripts/install-jdtls.sh` | Fixed version/build/checksum requires manual update | P2 |
| Single JDTLS startup path | FULLY IMPLEMENTED | `ftplugin/java.lua`, `lua/plugins/astrolsp.lua` | AstroLSP JDTLS handler is disabled; ftplugin starts JDTLS | P1 |
| Java executable resolution | PARTIALLY IMPLEMENTED | `ftplugin/java.lua` | Single `JAVA_HOME`; no automatic runtime discovery beyond PATH | P2 |
| Project root detection | FULLY IMPLEMENTED | `ftplugin/java.lua`, `lua/config/java/utils.lua` | Detection is marker-based and can select a parent/monorepo root | P2 |
| Separate JDTLS workspace per project | FULLY IMPLEMENTED | `ftplugin/java.lua` | Name/hash collision risk is low but workspace cleanup is manual | P2 |
| JDTLS completion/import/signature help | NOT VERIFIED | `ftplugin/java.lua` | Settings exist, but end-to-end completion was not independently tested | P2 |
| Diagnostics and semantic tokens | NOT VERIFIED | `ftplugin/java.lua`, `lua/plugins/astrolsp.lua` | Configuration exists; actual diagnostics and semantic behavior need runtime verification | P2 |
| Code lenses | PARTIALLY IMPLEMENTED | `ftplugin/java.lua`, AstroLSP codelens refresh | Implementation/reference lens settings exist; UI behavior needs runtime verification | P3 |
| Go to definition/implementation/references/rename | NOT VERIFIED | JDTLS default capabilities plus code-lens settings | No project-specific test evidence | P2 |
| Organize imports | PARTIALLY IMPLEMENTED | `lua/config/java/keymaps.lua` | Applies a source action but has no JDTLS-attached guard | P2 |
| Formatting | PARTIALLY IMPLEMENTED | `none-ls.lua`, `astrolsp.lua`, `keymaps.lua` | google-java-format, JDTLS, and AstroLSP formatting may compete; format behavior is unverified | P2 |
| Project reload | PARTIALLY IMPLEMENTED | Maven/Gradle reload and keymap | It executes `JdtUpdateConfig` if exposed but has little recovery validation | P2 |
| JDTLS restart/recovery | MISSING (original baseline) | No lifecycle module existed at initial audit | Follow-up adds explicit restart/status; automatic recovery remains missing | P1 |
| Java class/interface/enum/record/annotation creation | PARTIALLY IMPLEMENTED | `lua/config/java/files.lua`, Neo-tree integration | Source/set inference is limited and there are no custom annotations or records fields | P2 |
| JUnit test file creation | PARTIALLY IMPLEMENTED | `lua/config/java/files.lua` | Creates JUnit Jupiter boilerplate only; no test framework selection | P2 |
| Identifier/package validation | FULLY IMPLEMENTED | `lua/config/java/files.lua` | Unicode Java identifiers and package edge cases are not handled comprehensively | P3 |
| Duplicate file protection | FULLY IMPLEMENTED | `lua/config/java/files.lua` | Race-safe exclusive creation is not guaranteed in concurrent editor processes | P3 |
| Source-directory validation | FULLY IMPLEMENTED | `directory_context()` in `files.lua` | Only standard `src/main/java` and `src/test/java` layouts are supported | P2 |
| Constructor generation | NOT VERIFIED | `lua/config/java/codegen.lua` | Depends on JDTLS and title filtering | P2 |
| Getter/setter generation | NOT VERIFIED | `lua/config/java/codegen.lua` | Title filtering may miss localized or differently titled actions | P2 |
| toString generation | NOT VERIFIED | `lua/config/java/codegen.lua` | Title filtering may miss JDTLS action variants | P2 |
| equals/hashCode generation | NOT VERIFIED | `lua/config/java/codegen.lua` | Title filtering may miss JDTLS action variants | P2 |
| Override/implement generation | NOT VERIFIED | `lua/config/java/codegen.lua` | Depends on JDTLS action titles and editor context | P2 |
| Delegate generation | NOT VERIFIED | `lua/config/java/codegen.lua` | Depends on JDTLS action titles and editor context | P2 |
| Extract variable/refactor | PARTIALLY IMPLEMENTED | `lua/config/java/keymaps.lua` | JDTLS APIs and context-dependent behavior are not independently verified | P2 |
| Extract method/constant | PARTIALLY IMPLEMENTED | `lua/config/java/keymaps.lua` | Context selection and real runtime behavior are unverified | P2 |
| Logger generation | MISSING | No implementation or command | Only a generic JDTLS code-action menu exists | P2 |
| Maven commands | PARTIALLY IMPLEMENTED | `lua/config/java/maven.lua`, `commands.lua`, `build.lua` | Finite goals use async output; arbitrary Maven/plugin errors are not normalized | P1 |
| Gradle commands | PARTIALLY IMPLEMENTED | `lua/config/java/gradle.lua`, `commands.lua`, `build.lua` | Finite tasks use async output; arbitrary Gradle/plugin errors are not normalized | P1 |
| Wrapper detection | PARTIALLY IMPLEMENTED | `utils.lua` `find_executable()` | Now checks executable permission and resolves an installed fallback; still returns the fallback name if no system executable exists | P1 |
| Floating build output | FULLY IMPLEMENTED | `lua/config/java/build.lua` | Only one finite build/test task can run at a time; Spring long-running tasks use ToggleTerm | P2 |
| Build failure handling | PARTIALLY IMPLEMENTED | `lua/config/java/build.lua` | Maven/Gradle Java compiler diagnostics populate quickfix; other failures surface as exit status/output only | P2 |
| Maven/Gradle reload | PARTIALLY IMPLEMENTED | build modules | Reload depends on `JdtUpdateConfig` and no confirmation that import completed | P2 |
| Test execution | PARTIALLY IMPLEMENTED | Maven/Gradle test commands and JDTLS test keymaps | JDTLS test integration not independently verified end to end | P1 |
| Spring build-tool detection | FULLY IMPLEMENTED | `spring.lua` `build_tool()` | Maven wins if both root markers exist | P2 |
| Spring Run | PARTIALLY IMPLEMENTED | `spring.lua`, Maven/Gradle modules | Process lifecycle is implemented, but real applications are only partially verified | P1 |
| Spring Debug | NOT VERIFIED | `spring.lua`, `java-dap.lua`, JDTLS bundles | Real launch uses DAP and the JDTLS picker; no independent end-to-end debug evidence | P1 |
| Spring stop | PARTIALLY IMPLEMENTED | `spring.lua` `stop()` | Ctrl-C plus forced job stop exists, but process cleanup state is not modeled by a lifecycle callback | P1 |
| Spring terminal visibility | FULLY IMPLEMENTED | `spring.lua` `toggle_terminal()` | Requires an active process and is limited to one terminal | P2 |
| Spring floating controller | PARTIALLY IMPLEMENTED | `spring.lua` `open()` | Integrated for current project/run/DAP state but does not refresh live status or list services | P1 |
| Application restart | MISSING | No implementation | Stop followed by run requires separate actions | P2 |
| Application logs | MISSING | ToggleTerm exposes terminal output manually | No log capture/search/filter/export | P2 |
| Application status/health | MISSING | No HTTP or process-health probe | The controller infers status only from process/job and DAP state | P1 |
| Multiple Spring applications | MISSING | Module-global `spring_terminal` | Only one tracked terminal and no per-service identity | P1 |
| DAP adapter installation | FULLY IMPLEMENTED | `lua/plugins/mason.lua`, JDTLS bundle glob | Installation state is runtime-dependent | P1 |
| DAP UI | FULLY IMPLEMENTED | `lua/plugins/java-dap.lua` | DAP session lifecycle listeners close/open UI | P2 |
| Breakpoints/continue/step/terminate/restart | PARTIALLY IMPLEMENTED | `lua/config/java/keymaps.lua` | Keymaps exist; actual stepping behavior is not independently verified | P1 |
| Java main-class debugging | NOT VERIFIED | JDTLS DAP bundles plus `<Leader>jr` | Requires JDTLS-DAP launch provider and a real class/project | P1 |
| JUnit class/method test integration | NOT VERIFIED | `<Leader>jtC`, `<Leader>jtM`, Mason `java-test` | Adapter loads are not sufficient proof of test discovery/execution | P1 |

## 5. Java and JDTLS Audit

### Startup

`ftplugin/java.lua` performs project-root detection, Java executable resolution, workspace calculation, bundle discovery, and `jdtls.start_or_attach`. AstroLSP disables the `jdtls` handler, so the repository has one intended startup path. This is a good architectural decision and avoids an obvious competing automatic startup.

### Bundles

The debug bundle is discovered from the Mason package path. Test bundles are discovered from the Mason `java-test` package and explicitly exclude the runner-with-dependencies and JaCoCo agent jars. A missing or malformed package is not handled with installation guidance inside Lua.

### Runtime support

The only default JDTLS runtime is JavaSE-25, using `JAVA_HOME` or the executable derived JDK. The README documents manual addition of Java 21. That is a valid manual configuration path but not automatic per-project JDK selection or per-project toolchain detection.

### Capabilities

Completion, guesses, import suggestions, signature help, implementation/reference code lenses, diagnostics, and semantic-token settings are present. These features depend on JDTLS and are not end-to-end verified in this audit. Generic Neovim LSP actions provide definition, references, and rename once JDTLS attaches, but the repository has no explicit integration test or keymap audit for each operation.

### Error handling

Missing root, missing Java executable, and invalid `JAVA_HOME` produce notifications. Missing JDTLS or an incomplete launcher is not guarded inside `ftplugin/java.lua`; `require "jdtls"` and the launcher use assumed plugin/install state.

## 6. Code Generation and Refactoring Audit

File creation is the most complete code-generation feature. It validates Java identifiers and package segments, prevents existing-file overwrite, creates missing package directories, infers source sets from standard Maven/Gradle paths, supports Neo-tree destinations, and opens created files.

Limitations include:

- Only standard `src/main/java` and `src/test/java` layouts are recognized.
- Custom source sets are not inferred.
- Test framework selection is absent.
- The JUnit template is JUnit Jupiter-specific.
- Package inference does not parse module declarations or build-file custom package conventions.
- Unicode identifier validation is simplistic.
- Concurrent duplicate creation is protected only by exclusive file open, not by transaction or pre-write locking.

The code-generation commands are title-based JDTLS code-action filters. They are meaningful integrations but do not prove a command works for every JDTLS version/context. Extract variable, method, and constant call JDTLS APIs directly. The original audit found logger generation absent; it is now partially implemented as a context-dependent JDTLS action filter, as noted in the post-audit update.

## 7. Maven and Gradle Audit

Both build modules:

- detect the nearest project root,
- detect a project wrapper,
- fall back to a system executable,
- execute through a floating ToggleTerm terminal,
- expose reload commands for JDTLS,
- expose clean, compile/test/package/install or tasks/build/test/clean operations.

The wrapper implementation is not fully reliable: `find_executable` tests readability, not executable permission, and does not fall back to system Maven/Gradle if a wrapper exists but cannot execute. It also does not verify that an executable exists on `PATH`.

Gradle task discovery is only `gradle tasks`; there is no parsed task index or task runner. Build output is visible, but no structured failure parsing, build result state, test summary, or project reload lifecycle is maintained.

## 8. Spring Boot Audit

The Spring module has real process and DAP coordination:

- detects Maven or Gradle,
- runs Maven `spring-boot:run` or Gradle `bootRun`,
- tracks a ToggleTerm terminal job,
- blocks run/debug while another mode is active,
- sends Ctrl-C and a job-stop fallback,
- exposes terminal hide/show,
- opens a floating controller,
- calls `dap.continue()` for the JDTLS launch picker,
- closes/opens DAP UI through plugin listeners.

Limitations:

- process state is global and single-instance,
- stop does not wait for a confirmed exit,
- no restart operation exists,
- no application logs/service model exists,
- no HTTP health probe exists,
- no main-class scanning is implemented; it delegates discovery to DAP/JDTLS,
- no per-service ports or environment variables are modeled,
- the controller is a snapshot-style action panel, not a live dashboard,
- multiple Spring applications cannot be started independently.

The real Spring debug workflow and JDTLS test integration are not independently verified.

## 9. Debugging and Testing Audit

DAP UI, Mason adapter packages, JDTLS debug/test bundle discovery, breakpoint controls, stepping controls, and test keymaps are present.

The configuration is stronger than a pure install guide, but it does not establish end-to-end debugging or testing. Test class/method APIs depend on JDTLS test bundles and project test recognition. DAP launch depends on JDTLS and the Java launch provider.

Missing or weak areas include:

- no test discovery/status model,
- no test output tree,
- no test result actions beyond JDTLS methods,
- no test configuration selection,
- no Spring Boot profile/port/debug configuration,
- no verified DAP attach workflow,
- no session restart state beyond the generic DAP restart command.

## 10. Microservices Capability Audit

The matrix in this section records the pre-implementation baseline. Current
partial implementation status is listed under "Post-Audit Implementation
Update".

| Capability | Status | Evidence / File | Limitation | Missing Components | Estimated Complexity |
| --- | --- | --- | --- | --- | --- |
| Multi-service project detection | MISSING | No service/workspace manifest or scanner | Generic JDTLS project roots do not identify services | service/workspace manifest and recursive module scanner | High |
| Microservices workspace management | MISSING | No module | No shared workspace state | workspace registry and service switcher | High |
| Service registry/discovery | MISSING | No Eureka/Consul/Kubernetes integration | Spring dependencies do not imply service discovery support | registry configuration and discovery provider model | High |
| Service dependency management | MISSING | No dependency model | No implementation dependencies exist | service manifest with dependencies/profiles | High |
| Dependency graph | MISSING | No graph parser or UI | Maven/Gradle graphs are build graphs, not runtime service graphs | graph parser, model, and visualization | High |
| Independent service execution | MISSING | Spring module tracks one global terminal | Cannot start two services independently | per-service process registry | High |
| Start all services | MISSING | No orchestrator | Generic terminal commands cannot coordinate startup | service ordering and batch execution | High |
| Stop all services | MISSING | `spring.stop()` stops only current DAP/run | No service set | batch lifecycle controller | Medium |
| Restart individual service | MISSING | No restart operation | Run/stop are separate | process lifecycle state machine | Medium |
| Service-specific terminals | MISSING | Terminal helper creates generic float terminals | No persistent service identity | terminal registry | Medium |
| Service-specific logs | MISSING | ToggleTerm output only | No capture or ownership | log provider, capture, filtering | Medium |
| Health monitoring | MISSING | No probe implementation | Status means process/job state only | health endpoint/polling model | High |
| Port conflict detection | MISSING | No port model or scanner | No conflict check before run | port registry and process/OS probe | Medium |
| Environment variable management | MISSING | No environment config | Process inherits editor environment | profile/environment store | Medium |
| Per-service configuration | MISSING | No service model | Spring properties remain project-owned | service manifest and profile selection | High |
| Shared configuration | MISSING | No Spring Cloud Config integration | No Config Server awareness | shared-config provider model | High |
| API Gateway awareness | MISSING | No gateway detection | Generic Spring app detection only | gateway role/route model | High |
| Docker integration | MISSING | No Docker commands/modules | Host Docker presence is irrelevant | Docker CLI abstraction | High |
| Docker Compose integration | MISSING | No Compose parser/runner | No service composition awareness | Compose model and lifecycle commands | High |
| Database-per-service awareness | MISSING | No datasource inventory | Project files are not scanned | datasource/service manifest | Medium |
| Kafka integration | MISSING | No Kafka module | Kafka libraries/config are project-owned | broker lifecycle and topic awareness | High |
| RabbitMQ integration | MISSING | No RabbitMQ module | RabbitMQ libraries/config are project-owned | broker lifecycle and queue awareness | High |
| Redis integration | MISSING | No Redis module | Redis libraries/config are project-owned | Redis lifecycle and health model | High |
| Inter-service communication awareness | MISSING | No URL/client/discovery parser | Generic Java code is not analyzed | communication inventory/graph | High |
| Distributed debugging | MISSING | DAP has only local session support | No service endpoints or multi-process launch model | distributed attach/orchestration | High |
| Multi-service test execution | MISSING | No test orchestration | Maven/Gradle test commands operate on one root | aggregate test runner and manifest | High |
| Service dependency visualization | MISSING | No graph/UI | No service model to visualize | graph model and renderer | High |
| Service status dashboard | MISSING | No service dashboard | Spring controller is one-project snapshot UI | live status registry and dashboard | High |

The existing architecture could support microservices incrementally. Recommended extension points are a new workspace/service registry, process manager, manifest parser, status provider, and dashboard. No major rewrite is required for the first phase, but a single Spring terminal global is inadequate as a foundation without generalization.

## 11. Docker and Infrastructure Audit

The findings below describe the pre-implementation baseline. The later
Compose controls add partial project-level integration, not general Docker
management.

| Capability | Status | Evidence / Limitation |
| --- | --- | --- |
| Docker CLI integration | MISSING | No Docker command/module; host Docker installation is not project integration |
| Docker Compose support | MISSING | No Compose parser, runner, or lifecycle UI |
| Container lifecycle | MISSING | No start/stop/restart/remove implementation |
| Container logs/status | MISSING | No Docker inspection or log capture |
| Image management | MISSING | No image list/build/pull/remove implementation |
| Database containers | MISSING | No database container model |
| Redis | MISSING | No Redis container/infrastructure model |
| Kafka | MISSING | No Kafka container/infrastructure model |
| RabbitMQ | MISSING | No RabbitMQ container/infrastructure model |
| Infrastructure dashboard | MISSING | No infrastructure status source or UI |
| Environment configuration | MISSING | No `.env` or Compose environment integration |

## 12. Dashboard and UI Audit

The project has no integrated IDE-style dashboard. AstroNvim provides ordinary editor UI and a floating Spring Boot controller. The example dashboard in `lua/plugins/user.lua` is inactive because the file begins with `if true then return {} end`.

Existing UI components:

- one floating Spring controller,
- one floating build/run terminal,
- DAP UI,
- Neo-tree,
- ToggleTerm,
- standard AstroNvim status/tab UI.

Missing dashboard elements include project/runtime/build/JDTLS status, run application inventory, service health, test status, debug status, quick actions, and live refresh. The UI is a collection of independent floats and commands rather than one cohesive IDE surface.

## 13. Compatibility and Isolation Audit

### AstroNvim/Neovim

The setup targets AstroNvim v7 and Neovim 0.12.7. The README reports smoke-testing on 0.12.7. Lua syntax passed, but a live Neovim/plugin startup was not safe to execute for this audit because it could create plugin state or install dependencies.

### JDK

JDTLS is pinned and launched with JDK 25, while README documents manually adding JDK 21. Automatic project-specific runtime selection is not implemented. Build target remains the project's Maven/Gradle responsibility.

### Maven/Gradle

Both build files and wrappers are recognized for root detection. Maven and Gradle modules require a single root. Maven wrapper permission handling and Gradle multi-project task discovery are not robust.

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
- Maven/Gradle command names and wrapper preference claim.
- Spring controller and terminal commands.
- Debug and test keymaps.
- Mason package list and standalone JDTLS installation.

### Incomplete documentation

- Wrapper permissions: README says wrappers are preferred but does not state that readable-but-not-executable wrappers are not handled or that fallback is absent.
- JDTLS runtime support: manual JDK 21 configuration is documented, but automatic project-specific JDK selection is not.
- DAP/test status is clearly marked unverified.
- Spring run/stop behavior is partially verified, not proven across shell/process variants.
- Format-on-save may involve both none-ls and JDTLS formatter capabilities.

### Outdated or overstated documentation

- README's claim that "Java code generation and suggestions ... are working" is stronger than end-to-end evidence for all code actions.
- "The configured commands are working" is not established for every command under every wrapper/build layout.
- "JDTLS workspaces are separate per project" is implemented.
- "JDTLS status" is not exposed by a dashboard.

### Features documented but missing or weak

- Restart Spring application: missing.
- Application health/log/status: missing.
- Gradle task discovery beyond a generic `tasks` command: missing.
- JDTLS restart/recovery: missing.
- Logger generation: missing.
- Microservices features: absent.
- Docker/infrastructure features: absent.
- Integrated dashboard: absent.

### Implemented features missing from documentation

- Java test command keymaps are documented.
- Neo-tree Java creation mapping is documented.
- Extract variable/method/constant keymaps are documented.
- DAP UI open/close behavior is partially documented.
- Profile-specific workspace hash naming is documented.

## 15. Critical Bugs and Risks

This table combines original risks with follow-up status; historical
verification gaps remain open unless explicitly noted.

| Priority | Bug/Risk | Evidence | Impact |
| --- | --- | --- | --- |
| P0 | Core Java/DAP/test workflows still lack current end-to-end verification | Original audit had no live runtime test; follow-up only loaded modules and registered commands headlessly | Environment-specific failures may still block Java IDE use |
| P2 | Non-compiler build failures are not normalized into structured results | `lua/config/java/build.lua` | Compiler source diagnostics are parsed; other failures remain output/exit status |
| P1 | JDTLS has no explicit restart/recovery workflow | `ftplugin/java.lua` only calls `start_or_attach`; no stop/restart handler | Stale clients require manual recovery |
| P1 | Spring stop is an interrupt/fallback race | `spring.lua` sends Ctrl-C and force-stops after 1.5 seconds | It may leave descendants or stale job state in shells/process managers |
| P1 | Standalone Spring controller state is global and single-process | `lua/config/java/spring.lua` `spring_terminal` | The separate microservices registry can manage multiple services, but Spring controller remains single-app |
| P1 | Formatting sources may compete | none-ls google-java-format plus JDTLS/AstroLSP format capabilities | Cursor/save formatting can be inconsistent |
| P1 | JDTLS runtime support is fixed manually | One default JavaSE-25 runtime; no project toolchain discovery | Java 21/other projects require manual file changes |
| P2 | Project root detection can choose monorepo `.git` or nearest marker | `.git` is a marker, and Maven/Gradle modules are not explicit | Maven/Gradle may run in an unintended module/root |
| P2 | Code-action matching relies on action title text | `codegen.lua` title filters | Different JDTLS action titles can hide valid actions |
| P2 | Reload does not prove project import succeeded | Maven/Gradle reload only runs `JdtUpdateConfig` | Users receive no reload completion or failure result |
| P2 | Health monitoring and log management are basic | `lua/config/java/services.lua` | No health history, alert thresholds, log search, or structured log view |
| P2 | Dashboard file is disabled | `lua/plugins/user.lua` starts with `if true then return {} end` | A microservices controller exists, but no unified IDE dashboard |
| P2 | Neo-tree creation mapping may operate on stale or renamed nodes | Uses `state.tree:get_node()` and node.path | Destination behavior needs runtime verification |
| P3 | No Unicode identifier support | Lua identifier validation uses ASCII patterns | Valid Java identifiers outside the simple ASCII set may be rejected |

## 16. Missing Features

The following list is the original pre-implementation gap inventory. Several
items have since been partially implemented; the current status is summarized
in the post-audit update below.

Major missing features include:

- automatic JDTLS crash recovery and client health monitoring,
- automatic JDK/project runtime selection,
- explicit error notification when a build wrapper and system command are both unavailable,
- structured build/test result parsing,
- Gradle task discovery and Maven/Gradle multi-module UX,
- logger generation,
- confirmed process lifecycle callbacks and continuous health polling,
- Spring application health checks/log capture,
- independent multi-service process management,
- service dependency ordering and dependency graph,
- Docker image/container management beyond Compose commands,
- database, Redis, Kafka, and RabbitMQ awareness,
- service status dashboard,
- API gateway/distributed debugging awareness,
- test result UI,
- adapters for standalone Neovim and LazyVim,
- an integrated project dashboard.

## 17. Architecture Improvement Recommendations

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

## 18. Prioritized Implementation Roadmap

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
| JDTLS status and restart | PARTIALLY IMPLEMENTED | `lua/config/java/jdtls.lua`, `JavaJdtlsStatus`, `JavaJdtlsRestart` | Requires runtime verification against nvim-jdtls; restart reattaches the existing Java buffers only |
| Maven/Gradle build execution | PARTIALLY IMPLEMENTED | `lua/config/java/build.lua`, Maven/Gradle/test modules | Common Java compiler diagnostics populate quickfix; other plugin/dependency errors remain in captured output |
| Per-service start/stop/restart and terminal/log controls | PARTIALLY IMPLEMENTED | `lua/config/java/services.lua`, `lua/config/java/commands.lua` | Dependency ordering exists; process termination uses interrupt then force-stop; no runtime app test in this update |
| Dependency-aware startup/shutdown | PARTIALLY IMPLEMENTED | `topological_order()`, external dependency probes, `M.start()`, `M.stop_all()` in `services.lua` | External checks support TCP endpoints or HTTP URLs; no provider-backed infrastructure lifecycle |
| Spring profile/environment/JVM options | PARTIALLY IMPLEMENTED | Service manifest fields and start command in `services.lua` | Manifest is not a secrets store; profile changes restart the process; shell/runtime behavior needs project testing |
| Health checks and history | PARTIALLY IMPLEMENTED | `probe_health()`, `healthFailureThreshold`, `M.status_snapshot()` in `services.lua` | History is in-memory; URL health checks need curl; port checks are Linux `/proc` based and best-effort |
| Maven/Gradle test explorer | PARTIALLY IMPLEMENTED | `JavaTestExplorer`, XML report parser and targeted selectors in `tests.lua` | Reads generated XML; no live discovery, test watch mode, or IDE-native per-test debug |
| Multi-service test execution | PARTIALLY IMPLEMENTED | `JavaMicroservicesTestAll`, sequential runner in `tests.lua` | Sequential build goals only; no service startup/teardown fixture orchestration |
| JDTLS/DAP status | PARTIALLY IMPLEMENTED | `tests.lua` `M.status()` | Reports current attached client/session only; does not configure or prove a working launch |
| Remote microservice debug attach | PARTIALLY IMPLEMENTED | `JavaMicroservicesDebug`, manifest `debugHost`/`debugPort` | Requires user-configured JDWP on each service; one active DAP session; no coordinated multi-session debugging |
| Workspace dashboard and graph | PARTIALLY IMPLEMENTED | `lua/config/java/dashboard.lua`, service manifest metadata | Declared edges only; no source-code call analysis or live registry discovery |
| Docker Compose status | PARTIALLY IMPLEMENTED | `infrastructure.lua` `status_snapshot()` and dashboard | Runtime JSON format is CLI-version dependent; Compose file detection remains heuristic |
| Logger generation | PARTIALLY IMPLEMENTED | `JavaGenerateLogger`, `lua/config/java/codegen.lua` | JDTLS action is context-dependent and not independently verified |
| Audit documentation | FULLY IMPLEMENTED | This post-audit update and README sections | The post-update score is provisional pending end-to-end testing |

## 19. Overall Project Assessment

### Scoring

The first score below is the original pre-implementation baseline. The
follow-up estimate is a provisional evidence-based adjustment for the added
code; it does not award full credit for unverified runtime behavior.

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

- **Original pre-implementation baseline: 47/100**
- **Follow-up estimated score: 71/100 (provisional; implementation coverage, not runtime readiness)**
- **Microservices readiness: 12/20 (partial; dependency gates, external checks, port guard, and health alerts are implemented)**
- **New workflow statuses:** test explorer and workspace runs — PARTIALLY IMPLEMENTED; dashboard/Compose status — PARTIALLY IMPLEMENTED; remote service attach — PARTIALLY IMPLEMENTED.

### Next actions

1. Verify JDTLS restart/re-attachment and Java runtime status against a real project.
2. Verify JUnit, DAP, Spring run/debug, service lifecycle, and Compose commands end to end.
3. Verify compiler diagnostics and captured output against representative real Maven and Gradle projects.
4. Add live Eureka/Consul discovery, source-derived service-call analysis, and multi-session distributed debugging.
5. Add service fixture startup/teardown to workspace tests and persistent health-history storage.
