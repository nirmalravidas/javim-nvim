# javim-nvim

A Java development IDE setup for Neovim users who want
Java-focused tooling in a keyboard-driven, customizable editor. Built on an
isolated AstroNvim v7 profile, it brings together Java language support,
code-generation actions, debugging and testing integrations, and Spring Boot run controls.

The setup is Linux-focused. On the author's setup, Java code generation and
suggestions, the graphical Spring Boot controller, and the configured commands
are working. The default JDTLS 1.63.0 configuration was also smoke-tested with
Neovim 0.12.7, JDK 25, and a minimal Maven project. Other operating systems and
complete Java debugging/testing workflows have not been independently verified.

## Table of Contents

- [Installation](#installation)
  - [Manual Neovim upgrade on Linux](#manual-neovim-upgrade-on-linux)
  - [JDK and JDTLS setup](#jdk-and-jdtls-setup)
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

### 1. Check prerequisites

This setup currently targets Linux. Neovim 0.12.7 and JDK 25 were used for
testing. Install Neovim, Git, a JDK 25, `curl`, `tar`, and `sha256sum` first.
Maven or Gradle is needed for projects that use the corresponding build
system. A project's `mvnw` or `gradlew` wrapper is preferred when available.

The default JDTLS 1.63.0 requires JDK 25 to run. You can keep Java 17 or 21
installed for your projects and install JDK 25 alongside it; see
[JDK and JDTLS setup](#jdk-and-jdtls-setup).

### Manual Neovim upgrade on Linux

First check which Neovim the shell runs and where it came from:

```sh
command -v nvim
readlink -f "$(command -v nvim)"
nvim --version | head -n 2
```

Remove the old copy using the method that matches its installation. On
Debian/Ubuntu, remove a package-managed Neovim with:

```sh
sudo apt remove neovim
```

For an older tarball installed in the standard `/opt/nvim-linux-x86_64`
directory, remove only that directory:

```sh
sudo rm -rf /opt/nvim-linux-x86_64
```

Run the `/opt` command only if `readlink -f "$(command -v nvim)"` confirms
the old Neovim is inside that exact directory. If it is installed elsewhere
or through another package manager, use that package manager or remove only
the exact confirmed install directory. Do not remove `~/.config/nvim` or
`~/.local/share/nvim` unless you also intend to delete your Neovim settings
and data.

The following single command downloads the latest official stable Linux
x86_64 tarball from the [Neovim GitHub releases](https://github.com/neovim/neovim/releases/latest)
and extracts it under `/opt`:

```sh
curl -fL https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz -o /tmp/nvim-linux-x86_64.tar.gz && sudo tar -C /opt -xzf /tmp/nvim-linux-x86_64.tar.gz && rm /tmp/nvim-linux-x86_64.tar.gz
```

For ARM64 Linux, use the `nvim-linux-arm64.tar.gz` asset and directory name
instead. Add the extracted binary directory to `PATH` in `~/.bashrc` or
`~/.zshrc`:

```sh
export PATH="/opt/nvim-linux-x86_64/bin:$PATH"
```

Open a new terminal (or reload the shell configuration for your shell), then
verify the selected binary:

```sh
command -v nvim
nvim --version | head -n 2
```

If Neovim is also installed through a package manager, make sure the `/opt`
binary directory appears before the package manager's directory in `PATH`.
Check `command -v nvim` again to confirm which copy is selected.

### JDK and JDTLS setup

Check the Java executable currently selected by the shell:

```sh
java -version
readlink -f "$(command -v java)"
```

The JDTLS version pinned by this profile is launched on JDK 25 (see the
[upstream JDTLS requirements](https://github.com/eclipse-jdtls/eclipse.jdt.ls#requirements)).
If your laptop only has JDK 17 or 21, install a JDK 25 alongside it; do not
remove your existing JDK. On Debian/Ubuntu, first check whether your enabled
repositories provide it, then install it if available:

```sh
apt-cache policy openjdk-25-jdk
sudo apt install openjdk-25-jdk
```

If your distribution does not provide JDK 25, download a Linux JDK 25
archive from the [Eclipse Temurin downloads page](https://adoptium.net/temurin/releases/?version=25)
(choose JDK, Linux, your CPU architecture, and `.tar.gz`). Verify its SHA-256
using the checksum published with that download before extracting it into a
separate directory; do not overwrite or uninstall your existing JDK. Set
`JAVA_HOME` to the extracted JDK 25 directory only for the Neovim process.

```sh
cd /path/to/your/java-project
JAVA_HOME="/path/to/jdk-25" PATH="/path/to/jdk-25/bin:$PATH" NVIM_APPNAME=javim-nvim nvim .
```

For example, find installed JDK directories with `ls -d /usr/lib/jvm/*` and
use the actual JDK 25 directory on your system. `JAVA_HOME` must point to the
JDK root containing `bin/java`, not to `bin/java` itself and not to a JRE.
The `JAVA_HOME=... PATH=...` assignments above apply only to that Neovim
process and its child processes. They do not change the default Java in your
shell, other terminals, or other applications. After Neovim exits, check that
your default is unchanged:

```sh
java -version
```

To keep JDK 17 or 21 for compiling/running a project, register those JDKs as
project runtimes in `lua/config/java/jdtls.lua`; the JDTLS server runtime and
the project's Java version are separate. For any other supported Java
version, add another `JavaSE-<version>` entry with that JDK's installation
path. See
[Changing the Java version](#changing-the-java-version) for the exact Lua
example. Maven/Gradle projects should also declare their Java release or
toolchain in their own build file. The default JDTLS 1.63.0 supports project
language levels through Java 25; projects targeting newer Java releases may
need a newer JDTLS version.

### 2. Clone the profile

Clone into the dedicated profile directory. If that directory already exists,
back it up or choose another path first; do not overwrite an existing Neovim
configuration:

```sh
git clone https://github.com/nirmalravidas/javim-nvim.git ~/.config/javim-nvim
rm -rf ~/.config/javim-nvim/.git
cd ~/.config/javim-nvim
```

### 3. Install JDTLS

From the profile directory, run the installer:

```sh
./scripts/install-jdtls.sh
```

It resolves and downloads the selected Eclipse JDTLS version's archive,
verifies its official SHA-256 checksum, and installs it under the profile's
data directory. The script requires `curl`, `tar`, and `sha256sum`. If the
profile's data directory is removed, run the installer again.

### 4. Launch the profile

If the shell's default Java is already JDK 25, start the isolated Neovim
profile normally:

```sh
NVIM_APPNAME=javim-nvim nvim
```

If your default Java is JDK 17/21, keep it unchanged and use the
JDK-25-scoped launch command from [JDK and JDTLS setup](#jdk-and-jdtls-setup).

On first launch, Lazy.nvim and Mason install the configured plugins and tools.
Allow the initial plugin and package installations to finish, then open a Java
file inside a Maven or Gradle project. JDTLS starts when it detects the project
root. To launch Neovim directly in a project:

```sh
cd /path/to/your/java-project
# Use this if the shell's default Java is JDK 25:
NVIM_APPNAME=javim-nvim nvim .
# If the default is JDK 17/21, use the scoped JAVA_HOME/PATH command above.
```

After installation, you can use the optional `jvim` shell shortcut described
below for a shorter launch command.

If you use custom `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, or
`XDG_CACHE_HOME` values, Neovim places the matching `javim-nvim`
directory under those roots instead of the default locations listed above.
The JDTLS installer follows `XDG_DATA_HOME`.

## Optional `jvim` shell shortcut

After completing installation, you can add a short command to launch this
profile. If your system default Java is JDK 17/21, use this Bash/Zsh alias in
`~/.bashrc` or `~/.zshrc` and replace the example path with your JDK 25 path:

```sh
alias jvim='JAVA_HOME="/path/to/jdk-25" PATH="/path/to/jdk-25/bin:$PATH" NVIM_APPNAME=javim-nvim nvim'
```

Reload the file in the current shell (`source ~/.bashrc` or
`source ~/.zshrc`), or open a new terminal. This sets Java 25 only for the
`jvim` process and its children; the system default remains unchanged. If JDK
25 is already the default Java, the simpler alias
`alias jvim='NVIM_APPNAME=javim-nvim nvim'` is sufficient. Then use:

```sh
jvim                    # Open the profile in the current directory
jvim .                  # Open the current project directory
jvim /path/to/project   # Open a project directory
jvim Main.java          # Open a file with this profile
```

The alias applies the profile and JDK environment only to the `jvim` process;
running plain `nvim` or `java` continues to use your normal defaults. Build
tools launched from `jvim` inherit JDK 25, so set the project's Maven/Gradle
toolchain to 17/21 when that project must compile or run on that version.

For Fish with system Java 17/21, add this function to
`~/.config/fish/config.fish`, replacing the JDK path:

```fish
function jvim
    set -lx JAVA_HOME /path/to/jdk-25
    set -lx PATH /path/to/jdk-25/bin $PATH
    set -lx NVIM_APPNAME javim-nvim
    nvim $argv
end
```

Reload it with `source ~/.config/fish/config.fish`, or start a new Fish
session. In another POSIX-compatible shell, add this function to that shell's
interactive startup file:

```sh
jvim() {
  JAVA_HOME="/path/to/jdk-25" \
    PATH="/path/to/jdk-25/bin:$PATH" \
    NVIM_APPNAME=javim-nvim nvim "$@"
}
```

If JDK 25 is already your default, omit the `JAVA_HOME` and `PATH`
assignments from these shortcuts.

## Profile isolation

Start the profile with:

```sh
NVIM_APPNAME=javim-nvim nvim
```

This plain command uses the shell's current Java. If that is JDK 17/21,
launch with the scoped JDK 25 command from [JDK and JDTLS setup](#jdk-and-jdtls-setup)
instead; no global Java setting needs to change.

With that app name, Neovim uses these profile-specific directories:

| Purpose | Directory |
| --- | --- |
| Configuration | `~/.config/javim-nvim` |
| Data and plugins | `~/.local/share/javim-nvim` |
| State and logs | `~/.local/state/javim-nvim` |
| Cache | `~/.cache/javim-nvim` |

Mason packages, Lazy plugins, JDTLS workspaces, and IDE logs are stored under
these paths. Java projects remain wherever you keep your projects; the IDE
does not move them.

## Uninstallation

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
  ~/.config/javim-nvim \
  ~/.local/share/javim-nvim \
  ~/.local/state/javim-nvim \
  ~/.cache/javim-nvim
```

These commands target only the isolated `javim-nvim` profile
directories. If you use custom `XDG_CONFIG_HOME`, `XDG_DATA_HOME`,
`XDG_STATE_HOME`, or `XDG_CACHE_HOME` values, remove the corresponding
`javim-nvim` directory under each of those roots instead.

This does not delete your Java projects or uninstall system-wide tools such as
Neovim, Java, Git, Maven, Gradle, or Docker. Remove those separately with your
system's package manager only if you no longer use them.

## Requirements and installed tools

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
The profile uses the explicitly selected Eclipse JDTLS version, defaulting to
`1.63.0` (currently built as `202610191322`). The installer reads the
selected version's official Eclipse milestone metadata to find the build and
SHA-256 sidecar, then verifies the archive before extraction. It is installed
outside Mason's package directory. The AstroCommunity Java pack is not enabled,
so it cannot add another JDTLS startup configuration. Do not install or select
Mason's `jdtls` package for this profile.

Install the checksum-verified JDTLS build with:

```sh
./scripts/install-jdtls.sh
```

The installer reads `latest.txt` from the official milestone directory for
the selected version, downloads the matching `.sha256` sidecar, verifies the
archive, then installs to
`~/.local/share/javim-nvim/jdtls/1.63.0`. The default archive metadata is:

```text
https://download.eclipse.org/jdtls/milestones/1.63.0/latest.txt
SHA-256 sidecar:
https://download.eclipse.org/jdtls/milestones/1.63.0/jdt-language-server-1.63.0-202610191322.tar.gz.sha256
```

If the profile data directory is removed, run the installer again. The
Java filetype hook is `ftplugin/java.lua`; JDTLS configuration and version
selection are in `lua/config/java/jdtls.lua`.

### Selecting or upgrading the JDTLS version

The active version is selected by the `version` value near the top of
`scripts/install-jdtls.sh`:

```sh
version="1.63.0"
```

To select another published milestone, change only that version value and run
the installer again:

```sh
./scripts/install-jdtls.sh
```

The script resolves the latest build for that exact version from
`https://download.eclipse.org/jdtls/milestones/<version>/latest.txt`, fetches
the matching official `.sha256` file, and rejects a checksum mismatch. The
installer records the selected version under the profile data directory;
`lua/config/java/jdtls.lua` reads it automatically, so you do not need to
change another version constant or edit a build number/checksum. Restart
Neovim, then check `:JavaJdtlsStatus` and open a Java project. Internet access
to Eclipse's download host is required when installing a version that is not
already present. The selected version is stored at
`~/.local/share/javim-nvim/jdtls-version` by default (or under your custom
`XDG_DATA_HOME`).

Keep the previous version installed until the new one works. To roll back,
change `version` to the previous version in the installer and run it again.
Each release is installed in its own directory. Keep the standalone install
outside Mason's `packages` directory.

JDTLS workspaces are version-scoped under
`~/.local/share/javim-nvim/jdtls-workspaces/`, so switching server
versions does not reuse Eclipse workspace metadata. Keep the old workspace and
installation until the upgraded version works. To roll back, select the
previous version in `scripts/install-jdtls.sh`, run the installer, and restart
Neovim. Do not remove the whole `jdtls-workspaces` directory.

## Java language features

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
project root, selected server version, and workspace. Use `:JavaJdtlsRestart` or
`<Leader>jlr` to force-stop and restart JDTLS for the current Java project;
other Java buffers attached to the same client are reattached. If JDTLS is
missing or not executable, startup reports the expected launcher path and
installer command.

### Changing the Java version

There are three separate Java versions to consider:

1. **JDTLS launcher JDK:** The default JDTLS 1.63.0 requires JDK 25 to run.
   `JAVA_HOME` (or Java found on Neovim's `PATH`) selects this runtime. If you
   select another JDTLS release, check that release's launcher JDK requirement.
2. **Project JDK:** Add each installed project JDK to
   `java.configuration.runtimes` in `lua/config/java/jdtls.lua`. This makes
   JDK 17/21 available for matching projects while JDTLS itself still runs
   on JDK 25.
3. **Project build target:** Set the Java release/toolchain in that project's
   Maven `pom.xml` or Gradle build file. Registering a JDK with JDTLS does not
   change the project's compiler target.

For example, Maven projects can set `maven.compiler.release`, and Gradle
projects can set a Java toolchain:

```xml
<properties>
  <maven.compiler.release>21</maven.compiler.release>
</properties>
```

```groovy
java {
  toolchain {
    languageVersion = JavaLanguageVersion.of(21)
  }
}
```

For example, if `JAVA_HOME` points to JDK 25 and JDK 21 and 17 are also
installed, edit the `settings.java.configuration.runtimes` list in the
returned configuration in `lua/config/java/jdtls.lua`:

```lua
runtimes = {
  { name = "JavaSE-25", path = java_home, default = true },
  { name = "JavaSE-21", path = "/path/to/your/jdk-21" },
  { name = "JavaSE-17", path = "/path/to/your/jdk-17" },
},
```

Replace the example paths with the actual JDK installation roots (the
directory containing `bin/java`). If the system's default `java` is JDK 17 or
21, keep that JDK installed and use the one-command launch above with JDK 25.
The active JDTLS `1.63.0` and Java 25 are the tested default pair. Do not set
`JAVA_HOME` to JDK 17/21 for this JDTLS version; use those as project runtimes
instead. To select a different JDTLS version, change only the installer's
`version` value as described in
[Selecting or upgrading the JDTLS version](#selecting-or-upgrading-the-jdtls-version);
the installer automatically resolves the build and checksum. Other JDTLS/JDK
combinations have not been tested with this profile.

If you install Java 25 under the profile's data directory, you can still use
it by setting `JAVA_HOME` to its actual directory. For example:

```sh
JAVA_HOME="$HOME/.local/share/javim-nvim/jdks/jdk-25" \
  PATH="$HOME/.local/share/javim-nvim/jdks/jdk-25/bin:$PATH" \
  NVIM_APPNAME=javim-nvim nvim .
```

Restart Neovim after changing the JDK/JDTLS configuration. Check attached
clients with:

```lua
print(vim.inspect(vim.lsp.get_clients({ bufnr = 0 })))
```

Also make sure the project's own build file targets the intended Java release.

## Creating Java files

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

## Java code generation and refactoring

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

## Maven, Gradle, and Spring Boot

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
Press `<C-q>` in the run terminal or the Java buffer that started it to hide or
show the terminal without stopping the application. You can also use
`:JavaSpringTerminal` or `<Leader>jst` from another buffer.
Debug requires a Java source buffer with JDTLS attached. JDTLS supplies the
Java launch picker; select the Spring Boot main class if prompted. DAP UI opens
when debugging starts and closes when the session ends. Java debug launches use
the internal DAP console to avoid terminal-launch timeouts; programs requiring
interactive standard input need a terminal-based launch configuration.

The author confirms that the graphical controller and configured commands work
on their setup. The controller panel and fake-wrapper run/stop lifecycle have
also been smoke-tested independently. A temporary Spring Boot application was
started, its HTTP endpoint was checked, and the controller stopped the process.
A real Spring Boot debug launch has not been independently verified end to end.

## Java workspace dashboard

Use `:JavaDashboard` or `<Leader>jv` to open a project dashboard with current
JDTLS/DAP status, latest build result, test report totals, microservice process
and health state, and Docker Compose container status. Press `r` to refresh,
`m` for the microservices controller, `t` for the test explorer, `c` for Compose
status, `b` for latest build output, and `q` to close it. Compose status is
read-only; it does not start containers.

## Microservices workspace controller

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

## Spring service lifecycle and logs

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
state directory at `services/<name>.log`. Use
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

## Java tests and DAP status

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

## Docker and Docker Compose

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

## Debugging and tests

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

## Configuration map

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

## Maintenance and troubleshooting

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

## Verification status

Verified so far:

- On the author's setup, Java code generation and suggestions, the graphical
  Spring Boot controller, and the configured commands are working.
- Neovim's config, data, state, and cache paths resolve to the isolated
  `javim-nvim` directories.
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

## License

The configuration in this repository is licensed under the MIT License; see
`LICENSE`. Third-party plugins, tools, and language servers retain their own
licenses and notices.
