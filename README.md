# Java Development Neovim

An IntelliJ IDEA-inspired Java development IDE setup for Neovim users who want
Java-focused tooling in a keyboard-driven, customizable editor. Built on an
isolated AstroNvim v7 profile, it brings together Java language support,
code-generation actions, debugging and testing integrations, and Spring Boot
run controls. It is an independent community configuration, not an IntelliJ
IDEA product or an officially affiliated project.

The setup is Linux-focused. On the author's setup, Java code generation and
suggestions, the graphical Spring Boot controller, and the configured commands
are working. The pinned JDTLS 1.63.0 configuration was also smoke-tested with
Neovim 0.12.7, JDK 25, and a minimal Maven project. Other operating systems and
complete Java debugging/testing workflows have not been independently verified.

## Table of Contents

- [Installation](#installation)
- [Optional `jvim` shell shortcut](#optional-jvim-shell-shortcut)
- [Profile isolation](#profile-isolation)
- [Uninstallation](#uninstallation)
- [Requirements and installed tools](#requirements-and-installed-tools)
  - [Selecting or upgrading the JDTLS version](#selecting-or-upgrading-the-jdtls-version)
- [Java language features](#java-language-features)
  - [Changing the Java version](#changing-the-java-version)
- [Creating Java files](#creating-java-files)
- [Java code generation and refactoring](#java-code-generation-and-refactoring)
- [Maven, Gradle, and Spring Boot](#maven-gradle-and-spring-boot)
- [Java workspace dashboard](#java-workspace-dashboard)
- [Microservices workspace controller](#microservices-workspace-controller)
- [Spring service lifecycle and logs](#spring-service-lifecycle-and-logs)
- [Java tests and DAP status](#java-tests-and-dap-status)
- [Docker and Docker Compose](#docker-and-docker-compose)
- [Debugging and tests](#debugging-and-tests)
- [Configuration map](#configuration-map)
- [Maintenance and troubleshooting](#maintenance-and-troubleshooting)
- [Verification status](#verification-status)
- [License](#license)


## Installation

<details>
<summary>Show / hide section content</summary>

### 1. Check prerequisites

This setup currently targets Linux. Neovim 0.12.7 and JDK 25 were used for
testing. Install Neovim, Git, a JDK 25, `curl`, `tar`, and `sha256sum` first.
Maven or Gradle is needed for projects that use the corresponding build
system. A project's `mvnw` or `gradlew` wrapper is preferred when available.

Check that Java 25 is available:

```sh
java -version
```

If needed, set `JAVA_HOME` to your JDK 25 installation in your shell startup
file. For the current terminal session:

```sh
export JAVA_HOME="/path/to/jdk-25"
export PATH="$JAVA_HOME/bin:$PATH"
```

### 2. Clone the profile

Clone into the dedicated profile directory. If that directory already exists,
back it up or choose another path first; do not overwrite an existing Neovim
configuration:

```sh
git clone https://github.com/nirmalravidas/java-development-nvim.git \
  ~/.config/java-development-nvim
rm -rf ~/.config/java-development-nvim/.git/
cd ~/.config/java-development-nvim
```

### 3. Install JDTLS

From the profile directory, run the installer:

```sh
./scripts/install-jdtls.sh
```

It downloads the pinned Eclipse JDTLS archive, verifies its SHA-256 checksum,
and installs it under the profile's data directory. The script requires
`curl`, `tar`, and `sha256sum`. If the profile's data directory is removed,
run the installer again.

### 4. Launch the profile

Start the isolated Neovim profile:

```sh
NVIM_APPNAME=java-development-nvim nvim
```

On first launch, Lazy.nvim and Mason install the configured plugins and tools.
Allow the initial plugin and package installations to finish, then open a Java
file inside a Maven or Gradle project. JDTLS starts when it detects the project
root. To launch Neovim directly in a project:

```sh
cd /path/to/your/java-project
NVIM_APPNAME=java-development-nvim nvim .
```

After installation, you can use the optional `jvim` shell shortcut described
below for a shorter launch command.

If you use custom `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, or
`XDG_CACHE_HOME` values, Neovim places the matching `java-development-nvim`
directory under those roots instead of the default locations listed above.
The JDTLS installer follows `XDG_DATA_HOME`.

</details>

## Optional `jvim` shell shortcut

<details>
<summary>Show / hide section content</summary>

After completing installation, you can add a short command to launch this
profile. For Bash or Zsh, add this line to `~/.bashrc` or `~/.zshrc`:

```sh
alias jvim='NVIM_APPNAME=java-development-nvim nvim'
```

Reload the file in the current shell (`source ~/.bashrc` or
`source ~/.zshrc`), or open a new terminal. Then use:

```sh
jvim                    # Open the profile in the current directory
jvim .                  # Open the current project directory
jvim /path/to/project   # Open a project directory
jvim Main.java          # Open a file with this profile
```

The alias applies `NVIM_APPNAME` only to the `nvim` process; running plain
`nvim` continues to use your normal profile.

For Fish, add this function to `~/.config/fish/config.fish`:

```fish
function jvim
    env NVIM_APPNAME=java-development-nvim nvim $argv
end
```

Reload it with `source ~/.config/fish/config.fish`, or start a new Fish
session. In another POSIX-compatible shell, add this function to that shell's
interactive startup file:

```sh
jvim() {
  NVIM_APPNAME=java-development-nvim nvim "$@"
}
```

</details>

## Profile isolation

<details>
<summary>Show / hide section content</summary>

Start the profile with:

```sh
NVIM_APPNAME=java-development-nvim nvim
```

With that app name, Neovim uses these profile-specific directories:

| Purpose | Directory |
| --- | --- |
| Configuration | `~/.config/java-development-nvim` |
| Data and plugins | `~/.local/share/java-development-nvim` |
| State and logs | `~/.local/state/java-development-nvim` |
| Cache | `~/.cache/java-development-nvim` |

Mason packages, Lazy plugins, JDTLS workspaces, and IDE logs are stored under
these paths. Java projects remain wherever you keep your projects; the IDE
does not move them.

</details>

## Uninstallation

<details>
<summary>Show / hide section content</summary>

Close any Neovim sessions started with this profile. If you added the optional
`jvim` alias or function, remove it from your shell startup file (`~/.bashrc`,
`~/.zshrc`, `~/.config/fish/config.fish`, or the file you added it to), then
start a new shell.

To completely remove the profile and its downloaded plugins, Mason packages,
JDTLS installation/workspaces, logs, and caches, first back up any personal
changes inside the configuration directory. Then remove these profile-specific
directories:

```sh
rm -rf \
  ~/.config/java-development-nvim \
  ~/.local/share/java-development-nvim \
  ~/.local/state/java-development-nvim \
  ~/.cache/java-development-nvim
```

These commands target only the isolated `java-development-nvim` profile
directories. If you use custom `XDG_CONFIG_HOME`, `XDG_DATA_HOME`,
`XDG_STATE_HOME`, or `XDG_CACHE_HOME` values, remove the corresponding
`java-development-nvim` directory under each of those roots instead.

This does not delete your Java projects or uninstall system-wide tools such as
Neovim, Java, Git, Maven, Gradle, or Docker. Remove those separately with your
system's package manager only if you no longer use them.

</details>

## Requirements and installed tools

<details>
<summary>Show / hide section content</summary>

The setup uses Neovim, a JDK, and either Maven or Gradle for a project. Maven
and Gradle wrapper scripts (`mvnw` and `gradlew`) are preferred when present;
otherwise their system commands are used.

Mason's automatic package list includes:

- `lua-language-server`
- `stylua`
- `google-java-format`
- `java-debug-adapter`
- `java-test`
- `vscode-spring-boot-tools` (Spring Boot `application.yml` and
  `application.properties` language support)
- `tree-sitter-cli`
- `debugpy` (used for Python debugging, not Java)

The Spring Boot language server provides Spring-specific completion and
navigation in `application.yml` and `application.properties`. It is installed
through Mason on first launch; allow Mason's automatic installation to finish,
restart Neovim, then reopen the configuration file. The Spring Boot JDTLS
extension is also added to project sessions for Java-side Spring support. Use
`:checkhealth spring_boot` if the language server does not attach.

JDTLS is intentionally not installed through Mason's moving `jdtls` package.
The profile always uses the explicitly pinned Eclipse JDTLS `1.63.0`
installation, currently built as `202610191322`. It is installed outside
Mason's package directory. The AstroCommunity Java pack is not enabled, so it
cannot add another JDTLS startup configuration. Do not install or select
Mason's `jdtls` package for this profile.

Install the checksum-verified JDTLS build with:

```sh
./scripts/install-jdtls.sh
```

The installer verifies the archive SHA-256 before extraction. It installs to
`~/.local/share/java-development-nvim/jdtls/1.63.0`. The pinned archive is:

```text
https://download.eclipse.org/jdtls/snapshots/jdt-language-server-1.63.0-202610191322.tar.gz
SHA-256: b1f2abe0b3cccb462cf64fb4a5587c7d09df60cf8be7748b152cbd89d018bdc4
```

If the profile data directory is removed, run the installer again. The
Java filetype hook is `ftplugin/java.lua`; JDTLS configuration and version
selection are in `lua/config/java/jdtls.lua`.

### Selecting or upgrading the JDTLS version

The active version is selected by `JDTLS_VERSION` in
`lua/config/java/jdtls.lua`:

```lua
local JDTLS_VERSION = "1.63.0"
local jdtls_root = data_root .. "/jdtls/" .. JDTLS_VERSION
```

The default remains `1.63.0`; normal plugin updates do not change it. Upgrade
only when you choose to, after confirming a stable release is available and
works with the JDK running the language server. Do not assume a version number
alone identifies a valid archive: use the exact official archive/build and
verify its published SHA-256 checksum. To opt in:

1. Update `version`, `build`, and `expected_sha256` in
   `scripts/install-jdtls.sh`. The archive URL is constructed from `version`
   and `build`.
2. Set `JDTLS_VERSION` in `lua/config/java/jdtls.lua` to the same version.
3. Run `./scripts/install-jdtls.sh`, restart Neovim, then check
   `:JavaJdtlsStatus` and open a Java project.

The old version is installed in its own directory, so keep it until the new
release works and restore `JDTLS_VERSION` to roll back. Keep the standalone
install outside Mason's `packages` directory.

JDTLS workspaces are version-scoped under
`~/.local/share/java-development-nvim/jdtls-workspaces/`, so switching server
versions does not reuse Eclipse workspace metadata. Keep the old workspace and
installation until the upgraded version works. To roll back, restore
`JDTLS_VERSION` to `1.63.0` and restart Neovim. Do not remove the whole
`jdtls-workspaces` directory.

</details>

## Java language features

<details>
<summary>Show / hide section content</summary>

Opening a Java file inside a project starts `nvim-jdtls` when a project root
is found. Root markers include `pom.xml`, Maven/Gradle wrapper scripts,
Gradle build/settings files, and `.git`. JDTLS uses a workspace directory
under the profile's data directory, with a separate workspace per project.

Configured Java support includes:

- JDTLS completion, method-argument guesses, and import suggestions.
- Signature help, implementation/reference code lenses, diagnostics, and
  semantic tokens.
- Treesitter highlighting and indentation for Java; the configured parsers
  also include Groovy, properties, YAML, XML, and SQL.
- `google-java-format` through none-ls, the Java format mapping below, and
  AstroLSP's enabled format-on-save behavior.
- Java debug and test adapter bundles loaded by JDTLS.
- Automatic LSP startup is disabled in AstroLSP for JDTLS so the
  `nvim-jdtls` filetype setup is the single startup path.

The JDTLS launcher and default project runtime use JDK 25. The setup uses
`JAVA_HOME` when set; otherwise it resolves `java` from Neovim's `PATH` and
derives the JDK home from that executable. That executable is passed
explicitly to JDTLS.

Use `:JavaJdtlsStatus` or `<Leader>jls` to show the current JDTLS client,
project root, pinned server version, and workspace. Use `:JavaJdtlsRestart` or
`<Leader>jlr` to force-stop and restart JDTLS for the current Java project;
other Java buffers attached to the same client are reattached. If JDTLS is
missing or not executable, startup reports the expected launcher path and
installer command.

### Changing the Java version

There are two distinct versions to set:

1. **Project JDK:** Add the installed JDK to
   `java.configuration.runtimes` in `ftplugin/java.lua`. Set `default = true`
   for the runtime you want JDTLS to use by default. Keep other installed
   runtimes in the list if you work on projects with different Java versions.
2. **Project build target:** Set the Java release/toolchain in that project's
   Maven `pom.xml` or Gradle build file. The JDTLS runtime entry does not
   change the project's compiler target.

For example, Maven projects can set `maven.compiler.release`, and Gradle
projects can set a Java toolchain:

```xml
<properties>
  <maven.compiler.release>25</maven.compiler.release>
</properties>
```

```groovy
java {
  toolchain {
    languageVersion = JavaLanguageVersion.of(25)
  }
}
```

For example, to keep Java 25 as the default while also making an app-local
JDK 21 available to projects:

```lua
runtimes = {
  { name = "JavaSE-25", path = java_home, default = true },
  { name = "JavaSE-21", path = vim.fn.stdpath("data") .. "/jdks/jdk-21" },
},
```

The active JDTLS `1.63.0` and Java 25 are the tested default pair. If you
install Java 25 under the profile's data directory instead of setting
`JAVA_HOME`, the relevant settings can look like:

```lua
local java25 = vim.fn.stdpath("data") .. "/jdks/jdk-25"
local jdtls_root = vim.fn.stdpath("data") .. "/jdtls/1.63.0"

-- In the JDTLS cmd:
cmd = {
  jdtls_root .. "/bin/jdtls",
  "--java-executable",
  java25 .. "/bin/java",
  "-data",
  workspace_dir,
}

-- In java.configuration.runtimes:
{ name = "JavaSE-25", path = java25, default = true }
```

Restart Neovim after changing the JDK/JDTLS configuration. Check attached
clients with:

```lua
print(vim.inspect(vim.lsp.get_clients({ bufnr = 0 })))
```

Also make sure the project's own build file targets the intended Java release.

</details>

## Creating Java files

<details>
<summary>Show / hide section content</summary>

Run `:JavaCreate` or press `<Leader>jn` (AstroNvim's default leader is
`<Space>`). Choose one of these types:

- Class
- Interface
- Enum
- Record
- Annotation
- JUnit test

The command infers the project, package, and source set from the current Java
file when possible. Otherwise, it prompts for `main` or `test` and a package
name. It creates missing package directories, rejects invalid Java
identifiers and existing files, and opens the new file.

You can skip the type picker with `:JavaCreate class` (or `interface`, `enum`,
`record`, `annotation`, or `test`).

To choose the destination explicitly, open Neo-tree, navigate to a directory
under `src/main/java` or `src/test/java`, select it, and press `<Space>jn`.
Selecting a file uses that file's parent directory. The mapping is limited to
Java source directories so files are not accidentally created elsewhere.
Neo-tree's `<Space>` mapping is disabled to make this shortcut available.

</details>

## Java code generation and refactoring

<details>
<summary>Show / hide section content</summary>

These are JDTLS code actions: they require JDTLS to be attached, and the
available actions depend on the class and cursor context.

| Command | Key | Action |
| --- | --- | --- |
| `:JavaCodeAction` | `<Leader>jGx` | Browse Java code actions |
| `:JavaGenerateConstructor` | `<Leader>jGc` | Generate constructor |
| `:JavaGenerateAccessors` | `<Leader>jGa` | Generate getters/setters |
| `:JavaGenerateToString` | `<Leader>jGt` | Generate `toString` |
| `:JavaGenerateEqualsHashCode` | `<Leader>jGe` | Generate `equals` and `hashCode` |
| `:JavaGenerateOverrides` | `<Leader>jGo` | Generate overrides/implementations |
| `:JavaGenerateDelegates` | `<Leader>jGd` | Generate delegate methods |
| `:JavaGenerateLogger` | `<Leader>jGl` | Browse JDTLS logger-generation action |

The logger command filters the JDTLS code-action menu; it is available only
when JDTLS offers a logger action for the current class and project. Additional
mappings:

| Key | Action |
| --- | --- |
| `<Leader>jrv` | Extract variable |
| `<Leader>jrm` | Extract method |
| `<Leader>jrM` | Extract constant |
| `<Leader>jo` | Organize imports |
| `<Leader>jf` | Format current Java buffer |
| `<Leader>jb` | Reload JDTLS project configuration |

</details>

## Maven, Gradle, and Spring Boot

<details>
<summary>Show / hide section content</summary>

Finite Maven/Gradle goals run asynchronously in a floating output window. The
runner captures stdout/stderr, reports the exit code, and parses common Maven
and Gradle Java compiler diagnostics into the quickfix list. Failed builds with
source diagnostics open quickfix automatically; use `:copen`/`:cnext` to
navigate them. Press `q` to close the output window, `<C-c>` to cancel a running
build, and `:JavaBuildOutput` to reopen the latest output. Only one finite
build/test command runs at a time.

A project wrapper is used if executable; otherwise the matching system
executable is resolved from `PATH`. If neither is executable, the command
reports an error instead of launching an unresolved command. Spring Boot
`spring-boot:run` and Gradle `bootRun` remain in ToggleTerm to preserve their
tracked process lifecycle and stop controls.

| Command | Key | Operation |
| --- | --- | --- |
| `:JavaMavenClean` | `<Leader>jmc` | `mvn clean` |
| `:JavaMavenCompile` | `<Leader>jmb` | `mvn compile` |
| `:JavaMavenTest` | `<Leader>jmt` | `mvn test` |
| `:JavaMavenPackage` | `<Leader>jmp` | `mvn package` |
| `:JavaMavenInstall` | `<Leader>jmi` | `mvn install` |
| `:JavaMavenReload` | `<Leader>jmu` | Reload Maven/JDTLS project |
| `:JavaGradleTasks` | `<Leader>jgt` | `gradle tasks` |
| `:JavaGradleBuild` | `<Leader>jgb` | `gradle build` |
| `:JavaGradleTest` | `<Leader>jgm` | `gradle test` |
| `:JavaGradleClean` | `<Leader>jgc` | `gradle clean` |
| `:JavaGradleBootRun` | — | `gradle bootRun` |
| `:JavaGradleReload` | `<Leader>jgu` | Reload Gradle/JDTLS project |
| `:JavaBuildOutput` | — | Reopen the latest finite build/test output |

The floating Spring Boot controller is available with
`:JavaSpringController` or `<Leader>jsc`. It shows the detected project/build
tool and current run/debug state; use `r`, `d`, `s`, or `q` to run, debug, stop,
or close it. `<Enter>` activates the action on the selected row.

| Command | Key | Operation |
| --- | --- | --- |
| `:JavaSpringController` | `<Leader>jsc` | Open the floating controller |
| `:JavaSpringRun` | `<Leader>jsr` | Run Maven `spring-boot:run` or Gradle `bootRun` |
| `:JavaSpringDebug` | `<Leader>jsd` | Start Java DAP debugging for a Spring Boot main class |
| `:JavaSpringStop` | `<Leader>jss` | Stop the controller's run or active DAP session |
| `:JavaSpringTerminal` | `<Leader>jst` | Hide/show the running Spring terminal |

Run detects Maven from `pom.xml`; otherwise it detects Gradle from its build
files. A project wrapper is preferred when present. Stop sends an interrupt to
the tracked run process and uses a termination fallback if it does not exit.
While the run terminal is focused, press `<C-q>` to hide or show it without
stopping the application. You can also use `:JavaSpringTerminal` or
`<Leader>jst` from another buffer.
Debug requires a Java source buffer with JDTLS attached. JDTLS supplies the
Java launch picker; select the Spring Boot main class if prompted. DAP UI opens
when debugging starts and closes when the session ends.

The author confirms that the graphical controller and configured commands work
on their setup. The controller panel and fake-wrapper run/stop lifecycle have
also been smoke-tested independently. A temporary Spring Boot application was
started, its HTTP endpoint was checked, and the controller stopped the process.
A real Spring Boot debug launch has not been independently verified end to end.

</details>

## Java workspace dashboard

<details>
<summary>Show / hide section content</summary>

Use `:JavaDashboard` or `<Leader>jv` to open a project dashboard with current
JDTLS/DAP status, latest build result, test report totals, microservice process
and health state, and Docker Compose container status. Press `r` to refresh,
`m` for the microservices controller, `t` for the test explorer, `c` for Compose
status, `b` for latest build output, and `q` to close it. Compose status is
read-only; it does not start containers.

</details>

## Microservices workspace controller

<details>
<summary>Show / hide section content</summary>

The microservices controller manages multiple Spring Boot services in the
current workspace. It first reads
`<workspace>/.java-ide/microservices.json`; if that file is absent, it falls
back to `microservices.json`, then to immediate child directories that contain
a Maven or Gradle Spring Boot project.

Example manifest:

```json
{
  "root": ".",
  "services": [
    {
      "name": "api-gateway",
      "path": "api-gateway",
      "build": "maven",
      "role": "gateway",
      "callsServices": ["orders"],
      "port": 8080,
      "debugPort": 5005,
      "healthUrl": "http://localhost:8080/actuator/health",
      "dependsOn": ["orders"],
      "externalDependencies": [
        { "name": "postgres", "host": "localhost", "port": 5432 },
        { "name": "config-server", "healthUrl": "http://localhost:8888/actuator/health" }
      ],
      "env": {
        "SPRING_PROFILES_ACTIVE": "local"
      }
    },
    {
      "name": "orders",
      "path": "orders",
      "build": "gradle",
      "healthUrl": "http://localhost:8081/actuator/health",
      "healthInterval": 5,
      "healthTimeout": 60,
      "healthFailureThreshold": 2
    }
  ]
}
```

`root` is optional. Relative service paths are resolved from the workspace root,
and `env` values are exported only for that service process. A custom `command`
can replace the default Maven `spring-boot:run` or Gradle `bootRun` command.
`externalDependencies` accepts TCP `host`/`port` checks or HTTP `healthUrl`
checks and blocks service startup until they are reachable. `healthTimeout`
and `healthInterval` control the wait; `healthFailureThreshold` controls how
many consecutive failed health checks mark a running service unhealthy and
trigger an alert. `port` enables a Linux listening-port conflict check before
launch; it only checks ports explicitly declared in the manifest and cannot
eliminate races with other processes.

`role`, `callsServices`, and `discovery`/`registry` are shown in the workspace
dashboard and its declared dependency/communication graph. They are manifest
metadata, not automatic Eureka/Consul registration or source-code discovery.
`debugPort` enables an nvim-dap attach configuration at `debugHost` (default
`127.0.0.1`). The service itself must be launched with a Java JDWP agent on
that port; only one DAP session is active at a time. Do not expose debug ports
to untrusted networks.

| Command | Operation |
| --- | --- |
| `:JavaMicroservicesController` | Open the floating service dashboard |
| `:JavaMicroservicesReload` | Reload the service manifest |
| `:JavaMicroservicesStartAll` | Start every registered service |
| `:JavaMicroservicesStopAll` | Stop every running registered service |
| `:JavaMicroservicesRestartAll` | Restart every registered service |
| `:JavaMicroservicesRestart [name]` | Restart one service |
| `:JavaMicroservicesStart [name]` | Start one service |
| `:JavaMicroservicesStop [name]` | Stop one service |
| `:JavaMicroservicesTerminal [name]` | Hide/show one service terminal |
| `:JavaMicroservicesLogs [name]` | Open one service log |

The dashboard keymaps are `<Leader>jms` to open it, `<Leader>jma` to start all,
`<Leader>jmz` to stop all, `<Leader>jmr` to restart all, and `<Leader>jmu` to
reload the manifest.

Inside the dashboard:

- `a` starts all services.
- `z` stops all services.
- `r` restarts all services.
- `s` starts the selected service.
- `x` stops the selected service.
- `t` hides or shows the selected service terminal.
- `u` refreshes the dashboard.
- `R` reloads the manifest.
- `d` attaches the Java debugger to the selected service if it has `debugPort`.
- `q` or `<Esc>` closes the dashboard.

`dependsOn` lists service names that must start before the service. Start-all
and individual start commands use dependency order and wait for each configured
health URL before starting dependents. Services without a `healthUrl` are
considered ready once their process is running. Unknown dependencies and
dependency cycles block startup. Start failures or health timeouts stop the
sequence; already-started dependencies are left running.

Health checks run with `curl` while the Neovim session and service process are
active. `healthInterval` is the probe interval in seconds (default `5`);
`healthTimeout` is the startup wait limit in seconds (default `60`). Stop-all
shuts services down in reverse dependency order. A service cannot be stopped
individually while an active dependent still needs it. Stopping sends an
interrupt and force-stops the terminal job if it does not exit within about
1.5 seconds. `curl` is required for URL checks; when it is unavailable the
health check reports an error and does not start downstream services.
External dependency TCP checks use Neovim's libuv socket support. HTTP
dependency and service health checks require `curl`.

</details>

## Spring service lifecycle and logs

<details>
<summary>Show / hide section content</summary>

The microservices manifest may define Spring profiles, JVM arguments, and a
log file:

```json
{
  "name": "orders",
  "path": "orders",
  "build": "maven",
  "profiles": ["local", "dev"],
  "jvmArgs": ["-Xms256m", "-Xmx1024m"],
  "logFile": "logs/orders.log",
  "healthUrl": "http://localhost:8081/actuator/health",
  "env": {
    "SERVER_PORT": "8081"
  }
}
```

Each service writes output to its configured log file, or to the profile's
state directory at `java-development-nvim/services/<name>.log`. Use
`:JavaMicroservicesLogs [name]` or press `o` in the microservices dashboard to
open the log. Press `e` in the dashboard to select a configured Spring profile;
if a running service uses that profile, it is restarted with the profile.
The first entry in `profiles` is used by default. JVM arguments are passed
through `JAVA_TOOL_OPTIONS`. Keep credentials out of the manifest; its
environment values are passed to a shell command when a service is launched.

Additional lifecycle commands:

| Command | Operation |
| --- | --- |
| `:JavaMicroservicesRestart [name]` | Restart one service |
| `:JavaMicroservicesLogs [name]` | Open one service log |
| `:JavaMicroservicesTestAll` | Run service tests sequentially |
| `:JavaMicroservicesDebug [name]` | Attach DAP to a configured service |

</details>

## Java tests and DAP status

<details>
<summary>Show / hide section content</summary>

`:JavaTestRunAll` runs `test` in the current Maven or Gradle project using the
captured build output and diagnostic quickfix integration. `:JavaTestResults`
reads Maven Surefire/Failsafe or Gradle XML reports and shows a summary.
`:JavaTestExplorer` browses cases in the latest XML reports: press `<Enter>` to
rerun a selected method, `c` to rerun its class, `a` to run all tests, and `r`
to reload reports. `:JavaTestStatus` reports JDTLS attachment, current DAP
session state, build system, and test runner status. `:JavaMicroservicesTestAll`
runs each manifest service's Maven/Gradle `test` goal sequentially and stops
the sequence on the first failure.

The explorer is report-backed rather than live JDTLS test discovery; run tests
once before opening it. Rerunning a parameterized or otherwise non-identifier
test name falls back to rerunning the whole class.

The existing JDTLS test commands remain:

- `<Leader>jtC` — run/debug the current test class
- `<Leader>jtM` — run/debug the nearest test method
- `<Leader>jtA` — run all project tests
- `<Leader>jtE` — open the report-backed test explorer
- `<Leader>jtR` — open test reports
- `<Leader>jtS` — show test/DAP status

DAP status and UI behavior are runtime-dependent on the Java DAP and Java test
Mason packages and are not proof of an end-to-end debugging result.

</details>

## Docker and Docker Compose

<details>
<summary>Show / hide section content</summary>

The infrastructure commands detect `compose.yaml`, `compose.yml`,
`docker-compose.yaml`, or `docker-compose.yml` and use Docker Compose v2 or
Docker Compose v1 when available.

| Command | Operation |
| --- | --- |
| `:JavaDockerStatus` | Check Docker and Compose availability |
| `:JavaDockerComposeUp` | Start Compose services in detached mode |
| `:JavaDockerComposeDown` | Stop and remove Compose services |
| `:JavaDockerComposeRestart` | Restart Compose services |
| `:JavaDockerComposePs` | Show Compose service status |
| `:JavaDockerComposeLogs` | Follow Compose logs |
| `:JavaDockerComposePull` | Pull Compose images |

`<Leader>jdi` opens Docker status; `<Leader>jds`, `<Leader>jdS`,
`<Leader>jdr`, and `<Leader>jdl` start, stop, restart, and follow Compose logs.

`:JavaDockerStatus` reports Docker/Compose availability and heuristically
recognizes PostgreSQL, MySQL, MongoDB, Redis, Kafka, and RabbitMQ references in
the Compose file. Use `:JavaDockerComposePs` to inspect actual container
status. These commands do not start or stop containers unless an explicit
Compose lifecycle command is run; `:JavaDockerComposePull` downloads images.

</details>

## Debugging and tests

<details>
<summary>Show / hide section content</summary>

Java DAP and DAP UI are configured with these mappings:

| Key | Action |
| --- | --- |
| `<Leader>jr` | Continue/start debugging |
| `<Leader>jdb` | Toggle breakpoint |
| `<Leader>jdc` | Continue |
| `<Leader>jdO` | Step over |
| `<Leader>jdI` | Step into |
| `<Leader>jdU` | Step out |
| `<Leader>jdR` | Restart |
| `<Leader>jdX` | Stop |
| `<Leader>jdu` | Toggle DAP UI |

JDTLS test mappings are `<Leader>jtC` to run/debug the current test class and
`<Leader>jtM` for the nearest test method. They depend on the Java test
extension and a recognized test in the project.

</details>

## Configuration map

<details>
<summary>Show / hide section content</summary>

- `ftplugin/java.lua`: JDTLS executable, project root detection, isolated
  workspace, runtime settings, and debug/test bundles.
- `lua/config/java/files.lua`: Java type and JUnit test file creation,
  package/source-set inference, and destination validation.
- `lua/config/java/codegen.lua`: JDTLS code-action filtering for the
  generation commands.
- `lua/config/java/commands.lua`: Java, Maven, Gradle, and Spring user
  commands, microservices controls, Java test reports, and Docker Compose
  actions.
- `lua/config/java/jdtls.lua`: JDTLS configuration, startup, status, and
  restart/re-attachment lifecycle.
- `lua/config/java/spring.lua`: floating Spring Boot run/debug/stop controller.
- `lua/config/java/services.lua`: microservices manifest discovery, per-service
  processes, profiles, health checks, and logs.
- `lua/config/java/tests.lua`: Maven/Gradle test execution, XML report summary,
  report-backed test explorer, targeted and workspace test runs, and JDTLS/DAP
  status.
- `lua/config/java/dashboard.lua`: unified JDTLS, test, build, microservice,
  health-history, and Compose container status.
- `lua/config/java/build.lua`: asynchronous build/test output capture, Java
  compiler diagnostic parsing, and quickfix integration.
- `lua/config/java/infrastructure.lua`: Docker/Compose availability and
  explicit Compose lifecycle commands.
- `lua/config/java/keymaps.lua`: Java and build/debug shortcuts.
- `lua/config/java/maven.lua`, `gradle.lua`, and `utils.lua`: build execution,
  wrapper selection, project-root lookup, and long-running terminal launch.
- `lua/plugins/java.lua`, `java-dap.lua`, and `astrolsp.lua`: Java LSP/DAP
  plugins and prevention of competing automatic JDTLS startup.
- `lua/community.lua`: YAML language support pack.
- `lua/plugins/spring-boot.lua`: Spring Boot language server configuration.
- `lua/plugins/autopairs.lua`: loads automatic bracket and quote pairing when
  entering insert mode.
- `lua/plugins/mason.lua`, `neo-tree.lua`, `none-ls.lua`, and
  `treesitter.lua`: installed tools, folder-targeted file creation,
  formatting, and language parsers.

</details>

## Maintenance and troubleshooting

<details>
<summary>Show / hide section content</summary>

- `:Lazy` opens the plugin manager. `lazy-lock.json` records the plugin
  revisions used by this setup.
- `:Mason` opens Mason's package manager. The formatters, debugger, test
  adapter, and other listed tools are installed there. JDTLS is installed
  separately by `scripts/install-jdtls.sh`; do not install Mason's moving
  `jdtls` package for this profile.
- If JDTLS does not attach, open a Java file inside a project containing one
  of the documented root markers, check attached clients with
  `vim.lsp.get_clients({bufnr=0})`, and verify that
  `JAVA_HOME` points to a JDK (not a JRE) or that `java` is on `PATH`.
- If the JDTLS package is missing, run `./scripts/install-jdtls.sh` from the
  configuration directory. The active launcher must exist at
  `jdtls/1.63.0/bin/jdtls` under this profile's data directory.
- If imports or code actions are initially missing, wait for JDTLS to finish
  importing the Maven or Gradle project, then retry. `:JavaMavenReload` or
  `:JavaGradleReload` requests a project reload.
- If build commands fail, confirm that the project wrapper is executable or
  that `mvn`/`gradle` is installed and available on `PATH`. Build output is
  shown in the build output window; use `:JavaBuildOutput` to reopen it. The
  quickfix list parses common Java compiler diagnostics, but not every plugin
  or dependency-resolution error.

</details>

## Verification status

<details>
<summary>Show / hide section content</summary>

Verified so far:

- On the author's setup, Java code generation and suggestions, the graphical
  Spring Boot controller, and the configured commands are working.
- Neovim's config, data, state, and cache paths resolve to the isolated
  `java-development-nvim` directories.
- JDTLS 1.63.0 attaches to Java projects using JDK 25; the server version is
  pinned and its downloaded archive checksum is verified by the installer.
- Java file-creation behavior and code-action filtering were tested.
- An isolated Maven/JUnit smoke test ran on JDK 25: 1 test passed.
- A temporary Spring Boot app returned its health response and was stopped
  through the controller.
- The Java DAP adapter and JDTLS launch provider load with JDTLS 1.63.0.
- Lua configuration syntax/formatting checks and a minimal Maven Java compile
  passed.
- The asynchronous build runner parsed a deliberate Java compiler error from
  an isolated offline Maven fixture. Controlled output also tested the Gradle
  diagnostic format; a Gradle executable is not available here, so a real
  Gradle project build was not tested.
- The report-backed test explorer, method/class selectors, sequential
  microservice test runner, dashboard snapshots, Compose JSON parsing, external
  TCP dependency gate, configured-port conflict check, health alert threshold,
  and DAP attach configuration were tested with temporary fixtures or mocks.
  No application or container was started for these checks.

Not yet independently verified end to end:

- Running JUnit tests through the Neovim/JDTLS Java test integration, Java DAP
  debugging, and the real Spring Boot debug workflow.
- Behavior on operating systems other than Linux.

</details>

## License

<details>
<summary>Show / hide section content</summary>

The configuration in this repository is licensed under the MIT License; see
`LICENSE`. Third-party plugins, tools, and language servers retain their own
licenses and notices.

</details>
