# agent-providers Specification

## Purpose
Lets users pick the Paseo agent providers they want in one add-on option. The add-on then keeps the installed agent CLIs and Paseo's enabled providers in line with that choice.

## Requirements

### Requirement: Provider selection option
The add-on SHALL expose one multi-select `providers` option on its Configuration tab. Its values are exactly the agent provider IDs of the pinned Paseo: its built-in providers `claude`, `codex`, `copilot`, `opencode`, `pi` and `omp` (Oh My Pi), plus the providers its bundled plugins register, `muse` (Muse Code), `antigravity` (Antigravity), `fx` (fx, from Paseo 0.16.0), `goose` (goose, from Paseo 0.17.0), `hermes` (Hermes Agent, from Paseo 0.17.4) and `mistral-vibe` (Mistral Vibe, from Paseo 0.22.2). Providers the owner deliberately excludes SHALL NOT be offered: `hoplite` (Hoplite, a sponsored plugin provider bundled from Paseo 0.11.3). An excluded provider SHALL be a plugin provider that Paseo only registers once it is configured, and the add-on SHALL never install its CLI or write its per-provider override. A supported plugin provider that Paseo only registers once it is configured (`fx`, `goose`, `hermes`) SHALL be registered through the same per-provider override the add-on writes for every supported provider, so it needs no setup in Paseo's own provider catalog. A supported plugin provider that Paseo registers without configuration (`mistral-vibe`) SHALL be controlled by the same override, so Paseo does not offer it while it is not selected. The default SHALL be `[pi]`.

#### Scenario: Fresh install
- **WHEN** the add-on is installed and started without changing its configuration
- **THEN** the `providers` option holds only `pi`, and Pi is the only provider Paseo offers

#### Scenario: Same list as Paseo
- **WHEN** the user opens the add-on Configuration tab
- **THEN** the `providers` option offers every provider the pinned Paseo can run except the excluded ones, and no others, and CI fails when the option and the pinned Paseo's provider list (minus the excluded providers) disagree

#### Scenario: Plugin provider offered
- **WHEN** the pinned Paseo registers a provider from one of its bundled plugins and that provider is not excluded
- **THEN** that provider appears in the `providers` option like a built-in one

#### Scenario: Plugin provider that needs configuration
- **WHEN** `providers` includes `fx`, `goose` or `hermes`, that CLI is usable and the add-on starts
- **THEN** the add-on writes that provider's per-provider override, Paseo registers and offers it without the user adding it from Paseo's provider catalog, and when it is not selected the override marks it disabled

#### Scenario: Excluded provider not offered
- **WHEN** the pinned Paseo bundles the Hoplite plugin provider and the add-on starts with any `providers` value
- **THEN** `hoplite` is not a value of the `providers` option, no Hoplite CLI is installed, and Paseo does not offer Hoplite

#### Scenario: Excluded provider would appear on its own
- **WHEN** a new pinned Paseo makes an excluded provider built in, or registers it without requiring configuration
- **THEN** CI fails the provider check, because Paseo would offer that provider without the add-on enabling it

#### Scenario: Invalid value rejected
- **WHEN** the user saves a `providers` value that is not one of the known IDs
- **THEN** Home Assistant rejects the configuration before the add-on starts

#### Scenario: Plugin provider registered without configuration
- **WHEN** the pinned Paseo registers `mistral-vibe` on its own and the add-on starts with `providers` set to `[pi]`
- **THEN** the add-on writes the `mistral-vibe` override disabled, and Paseo lists Mistral Vibe as disabled instead of enabled and not installed

### Requirement: Installed CLIs follow the selection
On each start, the add-on SHALL install the CLI of every selected provider, Pi included, into persistent storage and SHALL uninstall the CLI of every deselected provider it had installed. No provider CLI SHALL be part of the add-on image. Installing SHALL use the provider's distribution channel: the npm registry for providers published to npm, and the vendor's installer for the providers that are not. If the selection is unchanged and every selected provider is already at the version it would install, nothing SHALL be downloaded again.

#### Scenario: Select a provider
- **WHEN** the user adds `copilot` to `providers` and restarts the add-on
- **THEN** the Copilot CLI is installed and runnable inside the add-on

#### Scenario: Deselect a provider
- **WHEN** the user removes `codex` from `providers` and restarts the add-on
- **THEN** the Codex CLI is uninstalled from persistent storage

#### Scenario: Deselect Pi
- **WHEN** the user removes `pi` from `providers` and restarts the add-on
- **THEN** the `pi` command no longer exists in the container and Paseo does not offer Pi

#### Scenario: Unchanged selection
- **WHEN** the add-on restarts with the same `providers` value and no selected provider has a newer stable release
- **THEN** no provider CLI is downloaded again

#### Scenario: Oh My Pi runtime
- **WHEN** the user selects `omp`
- **THEN** the Oh My Pi CLI and the runtime it needs are installed, and both are removed when `omp` is deselected

#### Scenario: Deselect a vendor-installed provider
- **WHEN** the user removes `muse` from `providers` and restarts the add-on
- **THEN** the provider directory `/data/agents/bin/muse` is removed, the `muse` command no longer exists in the container, and its login and anything else under `/data/home` (including PATH lines the vendor installer added to shell profiles) are kept

### Requirement: Paseo providers follow the selection
On each start, before the daemon serves clients, the add-on SHALL turn on in Paseo every selected provider whose CLI is usable, and SHALL turn off every other supported provider. The add-on's selection SHALL override changes made in Paseo's settings.

#### Scenario: Enabled providers match the selection
- **WHEN** `providers` is `[pi, claude]` and both CLIs are usable
- **THEN** Paseo offers Pi and Claude and marks Codex, Copilot, OpenCode, Oh My Pi, Muse Code, Antigravity, fx, goose, Hermes and Mistral Vibe as disabled

#### Scenario: Plugin provider enabled
- **WHEN** `providers` is `[muse]` and the `muse` CLI is usable
- **THEN** Paseo offers Muse Code, using the same per-provider enable setting as a built-in provider

#### Scenario: All providers deselected
- **WHEN** `providers` is empty and the add-on starts
- **THEN** Paseo starts and marks every supported provider as disabled

#### Scenario: Toggle in Paseo is overridden
- **WHEN** the user enables a deselected provider in Paseo's settings and then restarts the add-on
- **THEN** that provider is disabled again

### Requirement: Failed installs never block startup
If a selected provider's CLI cannot be installed, cannot be downloaded, or does not run on the host architecture, the add-on SHALL log the failure, SHALL turn that provider off in Paseo, SHALL keep starting, and SHALL retry the install on the next start.

#### Scenario: Install fails
- **WHEN** `omp` is selected but its install fails (no network or unsupported platform)
- **THEN** the add-on log shows the failure, Paseo starts with Oh My Pi disabled, the other selected providers still work, and the next start tries the install again

#### Scenario: Vendor installer unreachable
- **WHEN** `antigravity` is selected, its CLI is not installed and the vendor's installer cannot be downloaded
- **THEN** the add-on log shows the failure, Paseo starts with Antigravity disabled, and the next start tries the install again

### Requirement: Credentials survive deselection
Deselecting a provider SHALL NOT delete its login, credentials or configuration from persistent storage.

#### Scenario: Re-select a provider
- **WHEN** the user deselects `claude`, restarts, then selects it again and restarts
- **THEN** Claude is reinstalled and is still logged in

### Requirement: Latest stable versions
On each start, the add-on SHALL look up the latest stable release of each selected npm-published provider's packages in the npm registry and SHALL install it when it differs from the installed version. A release marked as a prerelease SHALL NOT be installed. A maintainer-set hold for a provider SHALL take precedence over the lookup.

#### Scenario: New release published
- **WHEN** Claude is selected and a newer stable version of its CLI has been published since the last start
- **THEN** the next start installs the newer version and the add-on log names it

#### Scenario: Prerelease on the latest tag
- **WHEN** the registry's latest version for a selected provider is a prerelease
- **THEN** the add-on keeps the installed version and logs that the update was skipped

#### Scenario: Registry unreachable
- **WHEN** the add-on starts without access to the npm registry and Pi is already installed
- **THEN** Pi keeps its installed version, Paseo offers it, and the log says the update check was skipped

#### Scenario: Registry unreachable on a fresh install
- **WHEN** a new installation starts with the default `providers` value and no access to the npm registry
- **THEN** the add-on starts, Paseo marks Pi as disabled, the log explains why, and the next start tries again

### Requirement: Broken upgrades roll back
If a newer version of a provider installs but its CLI does not run, the add-on SHALL restore the previously installed version, SHALL keep that provider enabled, and SHALL NOT try the same failed version again on later starts.

#### Scenario: Upgrade fails its check
- **WHEN** the latest Codex release installs but `codex --version` fails
- **THEN** the previous Codex version is reinstalled and stays enabled, the log names the failed version, and the next start does not download that version again

#### Scenario: Fixed release follows
- **WHEN** a later stable Codex release is published after a failed one
- **THEN** the next start installs the later release

### Requirement: Pi-dependent setup waits for Pi
Setup steps that need the Pi CLI (installing default Pi packages and adding the Home Assistant MCP server to Pi) SHALL be skipped while Pi is not installed, and SHALL run on the first start after Pi is installed.

#### Scenario: Pi not installed
- **WHEN** `pi` is not selected, or its install failed
- **THEN** the add-on starts without errors from the Pi package or Pi MCP steps, and no default Pi package is recorded as offered

#### Scenario: Pi installed later
- **WHEN** Pi is installed on a later start
- **THEN** that start installs the default Pi packages

### Requirement: Vendor-installed providers
The add-on SHALL install a selected provider whose CLI is not published to npm, or only in a form the add-on's Alpine (musl) image cannot run (goose ships a glibc binary), with the vendor's own installer, into a directory of its own under persistent storage, with the directory that holds its CLI (the provider directory, or a subdirectory of it where the vendor's installer puts the command, as Hermes' does in its source checkout) on the agents' PATH. It SHALL NOT look such a provider up in the npm registry, and SHALL NOT download anything for one whose CLI already answers its version check. It SHALL record and log the version that CLI reports, without surrounding blanks. Upgrade of such a provider is the CLI's own responsibility; where the vendor's build for the add-on's image cannot update itself (goose's musl build has no `goose update`), running the vendor's installer again into the same directory updates it, and the next start records the new version. The vendor's installer SHALL run in a scratch working directory that is removed afterwards, and SHALL NOT be allowed to prompt (goose's interactive `goose configure` step and Hermes' setup steps are turned off). Where an environment variable of the add-on's base image breaks a vendor's installer, the installer SHALL run without it (Hermes' and Mistral Vibe's installers run without Home Assistant's `UV_EXTRA_INDEX_URL` and `PIP_EXTRA_INDEX_URL`). Where a vendor's installer would write outside the provider directory by default, the add-on SHALL point it into that directory (Mistral Vibe: uv itself without an install receipt or shell profile edits, the uv tool environment, its commands and the uv-managed Python, with no Python link in `~/.local/bin` and no persistent download cache). Where neither the CLI nor its installer can update it in place (Mistral Vibe), deleting the provider directory and restarting the add-on SHALL install the latest release. A vendor installer SHALL be stopped after the add-on's install time cap: 600 seconds by default, longer for a provider whose first install downloads and builds much more (Hermes: 1800 seconds); `PASEO_HA_PROVIDER_INSTALL_TIMEOUT` overrides the cap for every provider.

#### Scenario: Install on selection
- **WHEN** the user adds `muse` to `providers` and restarts the add-on
- **THEN** the Muse Code installer runs into `/data/agents/bin/muse`, `muse --version` succeeds there, and the `Providers:` log line names the reported version

#### Scenario: Install goose
- **WHEN** the user adds `goose` to `providers` and restarts the add-on
- **THEN** goose's installer runs non-interactively into `/data/agents/bin/goose` and installs its musl build, `goose --version` succeeds there, the `Providers:` log line names the version without the leading space goose prints, and nothing the installer downloaded is left in a working directory

#### Scenario: goose updated by its installer
- **WHEN** the user runs goose's installer again into `/data/agents/bin/goose` and restarts the add-on
- **THEN** nothing is downloaded by the add-on and the `Providers:` log line names the new version

#### Scenario: Install Hermes
- **WHEN** the user adds `hermes` to `providers` and restarts the add-on
- **THEN** Hermes' installer runs non-interactively, without its browser and computer-use tools and without the base image's extra Python package index, cloning Hermes into `/data/agents/bin/hermes/hermes-agent` and keeping its runtime under `/data/home/.hermes`; `hermes --version` succeeds from the checkout's `.hermes/bin`, that directory is on the agents' PATH, and the `Providers:` log line names the first line of the version Hermes reports

#### Scenario: Hermes updated with hermes update
- **WHEN** the user runs `hermes update` in a Paseo terminal and later restarts the add-on
- **THEN** nothing is downloaded by the add-on and the `Providers:` log line names the new version

#### Scenario: Deselect Hermes
- **WHEN** the user removes `hermes` from `providers` and restarts the add-on
- **THEN** `/data/agents/bin/hermes` is removed, and `/data/home/.hermes` (Hermes' settings, sessions and runtime) is kept

#### Scenario: Already installed
- **WHEN** the add-on restarts with a provider whose CLI already answers its version check, even after that CLI has updated itself
- **THEN** nothing is downloaded for it and the log line names the version the CLI now reports

#### Scenario: Nothing downloaded when not selected
- **WHEN** the add-on starts with `providers` set to `[pi]`
- **THEN** no vendor installer is fetched and no second provider directory is created

#### Scenario: Installer times out or is refused
- **WHEN** the vendor's installer fails, times out, or its CLI does not run afterwards
- **THEN** the add-on log shows the failure, Paseo starts with that provider disabled, and the next start tries again

#### Scenario: Installer exits non-zero after installing
- **WHEN** the vendor's installer exits non-zero but its CLI answers its version check afterwards
- **THEN** the add-on treats the provider as installed and enabled, logs the exit code, and does not reinstall it on the next start

#### Scenario: Install Mistral Vibe
- **WHEN** the user adds `mistral-vibe` to `providers` and restarts the add-on on an amd64 machine
- **THEN** Mistral Vibe's installer runs without the base image's extra Python package index and installs uv, a Python runtime and Mistral Vibe under `/data/agents/bin/mistral-vibe` only; `vibe-acp --version` succeeds from `/data/agents/bin/mistral-vibe/bin`, that directory is on the agents' PATH, the `Providers:` log line names the version `vibe-acp` reports, and Paseo runs a Mistral Vibe agent turn

#### Scenario: Mistral Vibe updated by reinstalling
- **WHEN** the user deletes `/data/agents/bin/mistral-vibe` and restarts the add-on with `mistral-vibe` selected
- **THEN** the installer runs again, installs the latest Mistral Vibe release and the `Providers:` log line names its version

#### Scenario: Deselect Mistral Vibe
- **WHEN** the user removes `mistral-vibe` from `providers` and restarts the add-on
- **THEN** `/data/agents/bin/mistral-vibe` is removed, and `/data/home/.vibe` (Mistral Vibe's sign-in, settings and sessions) is kept

### Requirement: Removing a vendor-installed provider
Deselecting a vendor-installed provider SHALL remove its whole directory from persistent storage, and SHALL NOT delete its login, credentials or configuration. This SHALL also hold for a directory left by an install that never finished (the add-on stopped before it recorded the provider as installed): on a start where that provider is not selected, its directory SHALL be removed.

#### Scenario: Uninstall keeps the login
- **WHEN** the user deselects `muse`, restarts, then selects it again and restarts
- **THEN** the provider directory is removed and recreated, and Muse Code is still logged in

#### Scenario: Unfinished install removed on deselection
- **WHEN** the add-on was stopped while installing `mistral-vibe`, and the user then removes `mistral-vibe` from `providers` and restarts the add-on
- **THEN** the partly written `/data/agents/bin/mistral-vibe` is removed, the log says so, and `/data/home/.vibe` is kept

### Requirement: Hermes gateway runtime
While `hermes` is selected and its CLI is installed, the add-on SHALL run and supervise Hermes' gateway runtime itself (in the foreground, declared as externally supervised), so that Hermes clients attach to it instead of starting one through the container's s6 supervisor. It SHALL restart the gateway when `hermes update` hands it back. Without `hermes` selected and installed it SHALL run no gateway and SHALL NOT retry. The gateway's logging SHALL stay in Hermes' own log directory.

#### Scenario: Hermes agent starts
- **WHEN** `hermes` is selected and installed, a model provider is configured for Hermes, and the user starts a Hermes agent in Paseo
- **THEN** the agent session starts and the turn reaches the configured model provider

#### Scenario: Paseo lists Hermes as available
- **WHEN** `hermes` is selected and installed and the add-on has started
- **THEN** Paseo lists Hermes as enabled and available, with Hermes' modes

#### Scenario: Gateway restarted after hermes update
- **WHEN** the user runs `hermes update` in a Paseo terminal and a newer Hermes is installed
- **THEN** the gateway is restarted on the new code without an add-on restart, and the next Hermes agent turn works

#### Scenario: No gateway without Hermes
- **WHEN** the add-on starts with `providers` that do not include `hermes`
- **THEN** no Hermes gateway process runs, the gateway service is not restarted, and the add-on log does not show a gateway start

### Requirement: Providers limited to some architectures
The add-on SHALL NOT download a selected provider on a machine architecture for which its vendor publishes no build that runs on the add-on's Alpine (musl) image, and SHALL keep that provider disabled there with a warning that names the architecture. Mistral Vibe SHALL be installed on amd64 (x86_64) only: Mistral publishes musl builds of `mistral-vibe` and its harness for x86_64 only, and on aarch64 uv would fall back to their source packages, which need a Rust toolchain the image does not have.

#### Scenario: Mistral Vibe selected on aarch64
- **WHEN** `providers` is `[pi, mistral-vibe]` and the add-on starts on an aarch64 machine
- **THEN** the log warns that `mistral-vibe` has no build for aarch64, its installer is not downloaded, no provider directory is kept, Paseo lists Mistral Vibe as disabled, and Pi works as usual

#### Scenario: Mistral Vibe selected on amd64
- **WHEN** `providers` is `[pi, mistral-vibe]` and the add-on starts on an amd64 machine
- **THEN** Mistral Vibe is installed and enabled like any other vendor-installed provider
