# Home Assistant Add-on: Paseo

![Supports aarch64 Architecture][aarch64-shield]
![Supports amd64 Architecture][amd64-shield]

Configure Home Assistant with coding agents.

[Paseo](https://paseo.sh) is a self-hosted daemon plus web UI for coding agents. This
add-on runs it on your Home Assistant machine and opens it from the HA sidebar, so an
agent can read and edit your Home Assistant configuration and check its work against the
live API instead of guessing.

Pick the agents you want in the `providers` option (Pi, Claude, Codex, Copilot, OpenCode,
Oh My Pi, Muse Code, Antigravity, fx, goose, Hermes, Mistral Vibe; Pi by default). On every start the add-on
installs the latest stable release of each selected npm CLI, installs the six remaining ones with
their vendor's own installer, and enables each in Paseo. The first start needs internet access.

## Table of contents

- [Installation](#installation)
- [Using Paseo from the sidebar](#using-paseo-from-the-sidebar)
- [Options reference](#options-reference)
- [Which settings live where](#which-settings-live-where)
- [Voice and dictation](#voice-and-dictation)
- [Remote access: relay vs. direct port](#remote-access-relay-vs-direct-port)
- [Agent providers](#agent-providers)
- [Logging in agents](#logging-in-agents)
- [Pi packages](#pi-packages)
- [Git access](#git-access)
- [Folders and storage](#folders-and-storage)
- [Editable agent configuration](#editable-agent-configuration)
- [What agents can do with Home Assistant](#what-agents-can-do-with-home-assistant)
- [Home Assistant MCP tools](#home-assistant-mcp-tools)
- [Bundled guidance and the safe edit workflow](#bundled-guidance-and-the-safe-edit-workflow)
- [Git snapshots and rollback](#git-snapshots-and-rollback)
- [Security and trust model](#security-and-trust-model)
- [Supported architectures](#supported-architectures)
- [Troubleshooting](#troubleshooting)
- [Known limitations](#known-limitations)

## Installation

Home Assistant renamed add-ons to **apps** in 2026.2. Same thing, new name; this
documentation still says add-on in places. The repository keeps its name because the
Supervisor derives the app id (`b498db88_paseo`) from the repository URL.

1. **Settings → Apps → Install app**, then the **⋮** menu (top right) → **Repositories**
   and add: `https://github.com/farajfarook/paseo-ha-addon`. Or use the **Show app**
   badge in the repository README, which does both steps in one click.
2. Pick **Paseo** from the **Paseo for Home Assistant** section and press **Install**. The
   pre-built image for your architecture is pulled from GHCR; nothing is built on the
   device.
3. Open **Show in sidebar** and **Start**. Options can be left at their defaults.
4. The **Paseo** entry appears in the HA side menu once the daemon is healthy — usually
   well under a minute on amd64/aarch64.

Updating works like any other app: **Update** on the app's page under **Settings → Apps**. `/data` (Paseo
state, agent logins, installed agents) survives updates and is included in HA backups.

Uninstalling deletes `/data`, but the daemon's server ID normally comes back the same on
a reinstall. It is derived from your Home Assistant instance ID (`/homeassistant/.storage/core.uuid`)
and the add-on, so the panel and paired Paseo apps recognise the new install as the same
host. If that file can't be read, the add-on uses a random ID, which survives restarts and
updates but not a reinstall. If the browser still
remembers an older ID (for example after restoring an older backup), the panel drops the
old host entry by itself and connects to the running daemon. Sessions from before the
uninstall are gone with `/data`.

## Using Paseo from the sidebar

Press **Paseo** in the side menu. The UI is served through Home Assistant Ingress, so it
uses your existing HA login — no host to add, no pairing code, no second password.

A **Home Assistant** project pointing at `/homeassistant` is created for you on first
start, so you can open a session immediately and ask something like:

> Add an automation that turns on the porch light at sunset, and make it stop after 23:00.

The agent edits `automations.yaml`, runs a configuration check, reloads automations,
verifies the entity state and reports the result — see
[bundled guidance](#bundled-guidance-and-the-safe-edit-workflow).

Terminals opened from Paseo run inside this container, with the same `HOME` and the same
environment the agents get, which is where you log agents in and run `ha` yourself.
Programs in a terminal keep running when the Paseo daemon restarts or crashes. Restarting or
updating the add-on closes all terminals, because the whole container restarts.

## Options reference

Set these under **Configuration** on the app's page (**Settings → Apps → Paseo**). All of them take effect on the next
add-on start.

| Option | Type / default | Effect |
|---|---|---|
| `workspace` | string, `/homeassistant` | Directory new terminals and agent sessions start in. Created if missing. Set it to another mapped path (e.g. `/share/paseo`) to work somewhere else by default. |
| `git_snapshot` | boolean, `false` | Keep `/homeassistant` under git for review and rollback. See [Git snapshots](#git-snapshots-and-rollback). |
| `providers` | list of `claude`, `codex`, `copilot`, `opencode`, `pi`, `omp`, `muse`, `antigravity`, `fx`, `goose`, `hermes`, `mistral-vibe`; default `[pi]` | The agent providers to offer, using Paseo's own provider IDs (`omp` is Oh My Pi, `muse` is Muse Code, `fx` is Vercel Labs' fx, `hermes` is Nous Research's Hermes Agent, `mistral-vibe` is Mistral Vibe, on amd64 only). Selected providers have their CLI installed into `/data/agents` and are enabled in Paseo; every other provider is uninstalled and disabled. `claude`, `codex`, `copilot`, `opencode`, `pi` and `omp` are installed from npm at their latest stable release; `muse`, `antigravity`, `fx`, `goose`, `hermes` and `mistral-vibe` are installed by their vendor's installer, which runs once (Muse Code is a ~336 MB download, goose ~160 MB, Hermes about 2 GB with its own Python and Node.js runtime, Mistral Vibe about 630 MB with its own Python), and the CLI updates itself afterwards (goose is updated by running its installer again, Hermes with `hermes update`, Mistral Vibe by deleting `/data/agents/bin/mistral-vibe` and restarting, see [Which versions are installed](#which-versions-are-installed)). Pi is installed the same way as the npm ones and is selected by default. A working `muse`, `antigravity`, `fx`, `goose`, `hermes` or `mistral-vibe` CLI is never downloaded again; an npm provider is downloaded again only when a newer stable release is out. A failed install only disables that provider. See [Agent providers](#agent-providers). |
| `env_vars` | list of `{name, value}`, `[]` | Environment variables exported to the daemon and therefore to every agent — e.g. `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`. **Only the names are logged, never the values.** |
| `password` | string, empty | Password required for direct-port access. It is never asked for on the sidebar/ingress path. See [Relay vs. direct port](#remote-access-relay-vs-direct-port). |
| `hostnames` | list of strings, `[]` | Extra DNS names the daemon accepts on the direct port (`PASEO_HOSTNAMES`), e.g. `paseo.example.com`, when you reach HA through a proxy or a custom name. |
| `log_level` | `trace`/`debug`/`info`/`warn`/`error`, `info` | Paseo daemon console log level, visible in the add-on **Log** tab. |
| `dictation` | boolean, `false` | Enable speech-to-text dictation in Paseo. |
| `voice_mode` | boolean, `false` | Enable full voice conversations in Paseo. |
| `speech_provider` | `local` / `openai`, `local` | Which speech engine backs dictation/voice when they are enabled. `openai` requires `OPENAI_API_KEY` in `env_vars`; voice mode also needs an OpenAI-compatible speech server (see [Voice and dictation](#voice-and-dictation)). |
| `worktrees_root` | string, empty | Directory where Paseo creates git worktrees, e.g. `/share/paseo-worktrees`. Created if missing. Empty means Paseo's default inside persistent storage (`/data/home/.paseo/worktrees`). |
| `relay` | boolean, unset | Force Paseo's encrypted relay on or off. Unset leaves the relay under Paseo's own control. See below. |

Port **`6767/tcp`** is declared but not published: map it in the **Network** tab only if
you want direct access from your LAN.

## Which settings live where

The add-on owns a handful of Paseo settings and deliberately leaves the rest to Paseo.

**Fixed by the add-on** (not exposed, do not fight them): the daemon listen address and
web UI (`PASEO_LISTEN`, `PASEO_WEB_UI_ENABLED`), `PASEO_HOME`, trusted-proxy handling,
console log format, and the process environment (`HOME=/data/home`, the agent config
dirs). Anything listed in the options table above is applied as an environment variable on
every start.

**Owned by Paseo's Settings screen** (never set by this add-on, so they stay editable and
survive restarts): MCP injection into agents, browser tools, auto-archive after merge,
terminal and agent profiles, plugins, system prompt append, skills
handling, git limits, and the voice LLM provider/model.

Because environment variables lock a setting in Paseo (the UI reports it as an override),
the add-on only uses them for options that are add-on-owned or start-up-only. If you set
one of the Paseo-owned settings through `env_vars` yourself, Paseo will show it as
overridden — that is expected.

**Owned by the add-on:** which agent providers are enabled (`agents.providers.<id>.enabled`).
It is set from the `providers` option on every start, so enabling or disabling a provider in
Paseo's Settings only lasts until the next restart. Other per-provider settings you add in
Paseo (labels, models, commands) are kept.

**Advanced:** Paseo's own config file is `/data/home/.paseo/config.json`, merged under the
environment variables above. Edit it from a Paseo terminal (stop the add-on first, or
restart afterwards so your editor and the daemon agree):

```sh
cat /data/home/.paseo/config.json
```

It is not reachable from File Editor or Samba — `/data` is private to the add-on. Anything
you want to edit comfortably belongs in `/config`.

## Voice and dictation

Both features are **off by default** because enabling them with `speech_provider: local`
downloads roughly **0.6–1 GB** of sherpa-onnx models (Parakeet STT, Kokoro TTS) into
`/data/home/.paseo/models/local-speech` on first use. The download happens once and
survives restarts and updates, and is part of `/data` backups.

- Turn them on individually with `dictation` and `voice_mode`.
- On the Alpine-based images shipped here the local engine may not load (the prebuilt
  ONNX runtime binary is glibc-linked). In that case the add-on turns dictation and voice
  mode off, downloads no models, and logs a warning; the daemon still starts. Use
  `speech_provider: openai` with `OPENAI_API_KEY` in `env_vars` instead — then nothing is
  downloaded and speech runs on OpenAI's servers.
- With `speech_provider: openai`, dictation uses OpenAI's transcription with
  `OPENAI_API_KEY`. Voice mode also speaks its replies, and OpenAI retired its hosted
  text-to-speech, so with Paseo 0.23 and later voice mode needs an OpenAI-compatible
  speech server (for example one you run on your network). Add `OPENAI_TTS_BASE_URL`
  (the server's URL, e.g. `http://192.168.1.20:8000/v1`) and `OPENAI_TTS_API_KEY` (its
  key; any value if it needs none, so your OpenAI key is not sent to it) to `env_vars`,
  or set the server in Paseo's voice settings (a server saved there is used instead of
  `env_vars`). Without one the add-on logs a warning and Paseo shows voice mode as
  unavailable; dictation keeps working. Use `https://` where the server supports it:
  over plain `http://` that key and the reply text cross your network unencrypted, so
  keep such a server on a trusted network.
- Turn detection for voice mode always runs locally and stays tiny.

## Remote access: relay vs. direct port

By default the add-on is reachable **only** through HA ingress: no host port is published,
the daemon listens on loopback, and the ingress adapter answers only the HA ingress proxy.

Two ways to reach Paseo from a phone, tablet or the desktop app:

| | Relay (recommended) | Direct port |
|---|---|---|
| Setup | Paseo → **Pair device**; nothing to map | Map `6767/tcp` in the **Network** tab **and** set `password` |
| Authentication | Pairing code + Paseo password if you set one | Paseo password, always |
| Exposure | Outbound-only connection via Paseo's encrypted relay | A LAN port with the web UI and API behind it |
| Works from | Any network, no port forwarding | Only where the HA host is reachable |
| Control | Unset `relay` = Paseo decides; `true`/`false` forces it | Independent of relay |

Leave `relay` **unset** if you want the state to be yours to toggle inside Paseo (it
persists across restarts). Set it to `true`/`false` to lock it from the add-on options.

For the direct port, also add any public DNS name you use to `hostnames`, otherwise the
daemon rejects the request with "Host not allowed". Without a password (a password of
only spaces counts as none) the port stays closed even when mapped — the add-on logs a
warning and the daemon remains loopback-only.
The sidebar path never asks for the password: nginx authenticates to the daemon for you.

The add-on's `password` option is the only daemon password. Paseo 0.20 and later can
also set one in the app (**Settings → Devices**) or with `paseo daemon set-password`;
that one would apply to the sidebar too, which would then ask for it. The add-on removes
such a password on its next start and logs a warning, so restarting the add-on always
gets you back into the sidebar. To protect direct access, set `password` here instead.

The same goes for **access control** (Paseo 0.23 and later, **Settings → Access** or
`paseo access enable`): with it on, every device needs an invite or the daemon password,
and the sidebar has neither, so phones or browsers you never invited would be locked out.
Home Assistant already decides who can open the sidebar, so the add-on turns access
control off on its next start and logs a warning. Paseo's invite requirement for relay
connections stays as Paseo set it.

## Agent providers

The `providers` option lists the same providers Paseo supports — its six built-in ones
plus the six it ships as bundled plugins. The one exception is Hoplite, a sponsored
provider bundled with Paseo 0.11.3 and later: the add-on does not offer it, does not
install its CLI and never enables it, so Paseo leaves it out. fx (Paseo 0.16.0 and later),
goose (Paseo 0.17.0 and later) and Hermes (Paseo 0.17.4 and later) are providers Paseo only lists
once they are configured;
the add-on configures them on every start, so you select them here instead of adding them
from Paseo's provider catalog. Mistral Vibe (Paseo 0.22.2 and later) is listed by Paseo on its
own; like every provider, it is enabled only while it is selected here.

| ID | Agent | Installed from |
|---|---|---|
| `pi` | Pi | npm `@earendil-works/pi-coding-agent` (on by default) |
| `claude` | Claude Code | npm `@anthropic-ai/claude-code` |
| `codex` | Codex | npm `@openai/codex` |
| `copilot` | GitHub Copilot CLI | npm `@github/copilot` (sign in with `copilot login` in a terminal, or set `COPILOT_GITHUB_TOKEN` in `env_vars`) |
| `opencode` | OpenCode | npm `opencode-ai` |
| `omp` | Oh My Pi | npm `@oh-my-pi/pi-coding-agent` plus the Bun runtime it needs (best effort, see [Known limitations](#known-limitations)) |
| `muse` | Muse Code (Meta) | the vendor's installer, `https://dev.meta.ai/install.sh`, into `/data/agents/bin/muse` |
| `antigravity` | Antigravity (Google) | the vendor's installer, `https://antigravity.google/cli/install.sh`, into `/data/agents/bin/antigravity` |
| `fx` | fx (Vercel Labs) | the vendor's installer, `https://fx.sh/setup.sh`, into `/data/agents/bin/fx` (sign in with `fx login` in a terminal, or set `AI_GATEWAY_API_KEY` in `env_vars`) |
| `goose` | goose (AAIF, formerly Block) | the vendor's installer, `https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh`, into `/data/agents/bin/goose` (its musl build; set up a model provider with `goose configure` in a terminal, or set `GOOSE_PROVIDER`, `GOOSE_MODEL` and that provider's API key in `env_vars`) |
| `hermes` | Hermes Agent (Nous Research) | the vendor's installer, `https://hermes-agent.nousresearch.com/install.sh`, which clones Hermes into `/data/agents/bin/hermes/hermes-agent` and keeps its own Python and Node.js runtime in `/data/home/.hermes` (choose a model provider with `hermes setup` or `hermes model` in a terminal, or set that provider's API key, e.g. `OPENROUTER_API_KEY`, in `env_vars`) |
| `mistral-vibe` | Mistral Vibe (Mistral AI) | the vendor's installer, `https://mistral.ai/vibe/install.sh`, which installs uv, its own Python and Mistral Vibe into `/data/agents/bin/mistral-vibe` (amd64 only; sign in with `vibe --setup` in a terminal, or set `MISTRAL_API_KEY` in `env_vars`) |

On every start the add-on installs the selected providers, removes the deselected ones and
sets each provider's enabled flag in Paseo. A provider is enabled only if it is selected
**and** its CLI runs; if an install fails, the log shows why, Paseo starts with that
provider disabled, and the next start retries. Deselecting a provider keeps its login and
settings under `/data/home`, so selecting it again restores them. With an empty list Paseo
starts with every provider disabled.

### Which versions are installed

No agent CLI is part of the add-on image, and the add-on does not pin their versions:

- **Latest stable, on every start.** The add-on asks the npm registry for each selected
  package's `latest` release and installs it when it differs from the installed one. A
  prerelease on the `latest` tag is ignored. A restart therefore picks up new agent releases
  without an add-on update.
- **No registry, no change.** If the registry can't be reached, installed providers keep
  their version and the log says the update check was skipped. A provider that was never
  installed stays disabled until a start with network access.
- **Broken upgrades roll back.** If a new release installs but its CLI does not run, the
  previous version is put back and stays enabled. That exact release is recorded in
  `/data/agents/.paseo-ha-providers.failed` and not tried again; the next newer release is.
- **Maintainer hold.** If a new agent release breaks with the Paseo version this add-on
  ships, an add-on update can hold that package at a known good version until it is fixed.
- **Muse Code, Antigravity and fx update themselves.** None is published to npm, so there is
  no release to look up and nothing to roll back to. The add-on runs the vendor's installer
  once, into a directory of its own under `/data/agents/bin`, and then leaves the CLI to
  update itself. Each start only checks that the CLI still runs and records the version it
  reports. Deselecting the provider deletes that whole directory (your login, kept under
  `/data/home`, is untouched). A vendor installer may also append a PATH line to your shell
  profile files under `/data/home`; the add-on sets `PATH` itself, so those lines are only a
  leftover and can be ignored.
- **goose is installed the same way but does not update itself.** Its musl build, the one that runs
  in the add-on, has no `goose update` command, so goose stays at the version first
  installed. To update it, run its installer again in a Paseo terminal. The installer
  downloads its archive into the current directory, so run it from a scratch directory:

  ```sh
  (
    scratch="$(mktemp -d)" || exit 1
    trap 'rm -rf -- "$scratch"' EXIT
    cd -- "$scratch" || exit 1
    curl -fsSL https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh \
      | GOOSE_BIN_DIR=/data/agents/bin/goose CONFIGURE=false bash
  )
  ```

  Deselecting and selecting `goose` again (with a restart each time) does the same. The
  next start records the new version.
- **Hermes is installed the same way and updates with `hermes update`.** Its installer clones
  Hermes' source into `/data/agents/bin/hermes/hermes-agent` and downloads its own Python,
  Node.js and Python dependencies (musl builds) into `/data/home/.hermes`: about 2 GB in total,
  and a few minutes on the start after you select it (the add-on gives it up to 30 minutes).
  The add-on installs it without Hermes' browser (Chromium) and computer-use tools, which have
  no builds for the add-on's Alpine image. While `hermes` is selected the add-on also keeps
  Hermes' gateway running (the background runtime its chats attach to; about 250 MB of
  memory), and its logs are in `/data/home/.hermes/logs`. Hermes does not update on its own:
  run `hermes update` in a Paseo terminal. The update restarts the gateway on the new code by
  itself, and the next start records the new version.
  Deselecting `hermes` deletes `/data/agents/bin/hermes`; `/data/home/.hermes` holds your
  Hermes settings and sessions as well as its runtime, so it is kept like any login (about
  1 GB). Delete that folder in a terminal if you no longer want Hermes and need the space.
- **Mistral Vibe is installed the same way but does not update itself.** Its installer puts uv,
  a Python 3.14 runtime and Mistral Vibe (about 630 MB in all) into
  `/data/agents/bin/mistral-vibe`, without touching your shell profile or `~/.local`. Mistral Vibe
  has no update command, so it stays at the version first installed. To update it, delete
  that folder in a Paseo terminal and restart the add-on: the start then installs the latest
  release (about half a minute) and logs its version.

  ```sh
  rm -rf /data/agents/bin/mistral-vibe
  ```

  Your sign-in, settings and sessions are in `/data/home/.vibe` and are kept. Mistral publishes
  its Alpine (musl) build for amd64 (x86_64) only, so on an aarch64 machine the add-on does not
  download it and leaves `mistral-vibe` disabled (see [Troubleshooting](#troubleshooting)).
- The start log has a `Providers: ...` line with each enabled provider's version.
- **Updating from Paseo's provider settings.** Paseo 0.17.0 and later show each provider's
  installed version and can offer to update Pi, Copilot, OpenCode and Oh My Pi from the app.
  In the add-on, restart it instead: each start installs the latest stable release from npm.
  Pi refuses the in-app update here ("pi cannot self-update this installation"), because the
  add-on, not a global npm install, manages it.

## Logging in agents

Pi is selected by default, so it is offered as a provider once the first start has
installed it (until you remove it from `providers`). To authenticate:

1. Open Paseo from the sidebar and start a terminal session.
2. Run the agent's login flow, e.g. `pi` (then its auth command), `claude`, `codex login`,
   `copilot login`, `opencode auth login`, `muse`, `agy`, `fx login`, `goose configure`,
   `hermes setup` or `vibe --setup`.
3. Or skip interactive login entirely by putting the provider key in `env_vars` (for
   example `ANTHROPIC_API_KEY`).

Credentials are stored under `/data/home` (`~/.claude`, `~/.codex`, `~/.pi/agent`, `~/.fx`,
`~/.vibe`, `~/.config`, `~/.local/...`), which is persistent, private to the add-on, and included in
HA backups. They are never written to the editable `/config` folder.

All agent CLIs come from the `providers` option. The npm ones are installed with npm into
`/data/agents/node_modules`, the vendor-installed ones into `/data/agents/bin/<provider>`,
and both are put first on `PATH`. Expect the first start after a change to take a while:
Muse Code alone is a ~336 MB download, and Hermes about 2 GB. On later starts each npm provider gets a quick
check against the npm registry and is downloaded again only when a newer stable release is
out; a vendor-installed CLI that still runs is never downloaded again.

## Git access

Agents can clone, pull and push without prompts in any of these ways. You can combine
them. The start log has one `Git access: ...` line listing the SSH keys in use and the
GitHub CLI state. It never shows key contents or tokens.

**GitHub CLI (recommended for GitHub).** `gh` is built into the image. Sign in once from a
Paseo terminal:

```sh
gh auth login        # GitHub.com → HTTPS → "Login with a web browser"; enter the code at github.com/login/device
gh auth status
```

The login is stored in `/data/home/.config/gh`, so it survives restarts, updates and is
included in backups. On every start git is set to use `gh` for `https://github.com` and
`https://gist.github.com`, unless you have set your own credential helper for them.
Agents can then push over HTTPS and use `gh pr create`, `gh issue list`, `gh run view` and
so on.

**Token in `env_vars`.** Add `GH_TOKEN` (or `GITHUB_TOKEN`) to `env_vars` to skip the
interactive login. `gh` and git over HTTPS use it. Prefer a
[fine-grained personal access token](https://github.com/settings/personal-access-tokens)
limited to the repositories agents need.

**SSH keys you already have.** Private keys in `/homeassistant/.ssh` and `/share/.ssh` are
picked up on every start and offered by `ssh` (and so `git`). They are used where they
are, never copied:

- A key readable by other users (common when it was copied in over Samba) is changed to
  mode `600`, and the log says so, because `ssh` refuses such keys.
- A key with a passphrase is skipped with a warning: agents cannot type passphrases.
- `known_hosts` files in those folders are trusted.
- Keys in `/homeassistant/.ssh` are never committed by `git_snapshot` (see
  [Git snapshots](#git-snapshots-and-rollback)).
- With more than five keys, servers may reject you before the right one is tried. Pin
  a key per host in `/data/home/.ssh/config`:

  ```
  Host gitea.local
    IdentityFile /share/.ssh/gitea_deploy
  ```

**A new key just for Paseo.** In a Paseo terminal run
`ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519` and add `~/.ssh/id_ed25519.pub` to
your git host (as a deploy key for one repository, ideally). `~/.ssh` is
`/data/home/.ssh`, so the key persists and is included in backups.

**Host keys.** The keys of github.com, gitlab.com and bitbucket.org are built in. Any
other host is accepted on first connection and remembered in `/data/home/.ssh/known_hosts`.
A host whose key changes is refused (remove the old entry with `ssh-keygen -R <host>` if the
change is expected). `ssh` runs in batch mode, so it fails instead of asking for a password.
To get interactive prompts in your own terminal sessions, add `BatchMode no` under `Host *`
in `/data/home/.ssh/config`, which is read before the add-on's settings and wins.

**Commit identity.** Set it once (stored in `/data/home/.gitconfig`):

```sh
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

All of these credentials are available to **every agent session**. See the
[security section](#security-and-trust-model).

## Pi packages

Pi is extended with [packages](https://pi.dev/packages) (extensions, skills, prompts, themes). The add-on installs these defaults the first time it starts:

| Package | What it adds | Setup |
|---|---|---|
| `@juicesharp/rpiv-todo` | A todo list the agent keeps up to date. Paseo shows it as a panel. | None. |
| `@juicesharp/rpiv-ask-user-question` | Structured multiple-choice questions instead of free-text guesses. Paseo shows them as dialogs. | None. |
| `pi-subagents` | Hands tasks to sub-agents. Paseo shows their activity. | None. |
| `pi-provider-litellm` | Use models through a LiteLLM proxy. | Run `/login litellm` in a Pi session, or add `LITELLM_BASE_URL` and `LITELLM_API_KEY` to `env_vars`. |
| `pi-web-access` | Web search and page fetching. | Works without a key. Add provider keys to `env_vars` or `/data/home/.pi/agent/web-search.json`. YouTube and video features need `yt-dlp` and `ffmpeg`, which the image does not include. |

Manage packages with Pi's own commands from a Paseo terminal. There is no add-on option and no file to edit:

```sh
pi list                          # what is installed
pi install npm:<package>         # add a package (or git:github.com/<user>/<repo>)
pi remove npm:<package>          # remove one, including a default
pi config                        # switch single extensions/skills on or off
pi install npm:<package>@<version>  # move a package to another version
pi update --extensions           # update packages that are not pinned to a version
```

- **Your changes persist.** Packages, their files and Pi's settings live in `/data`, so restarts, add-on updates and backup restores keep them.
- **A removed default stays removed.** The add-on offers each default once and records it in `/data/paseo-ha/pi-packages.offered`. To get one back, run `pi install` for it. To reset to the defaults, delete that file and restart: every default you removed is installed again.
- **New defaults arrive with updates.** When a release adds a default, it is installed once on the first start after the update. A release that only changes the version of a default does not touch your copy. Defaults are pinned to a version, and `pi update --extensions` never moves a pinned package. To upgrade one, install the version you want (`pi install npm:<package>@<version>` replaces the pinned entry), or install it without a version (`pi install npm:<package>`) so `pi update --extensions` keeps it current.
- **Offline.** Defaults need network access to install. If one fails, the add-on logs a warning, still starts and tries again on the next start. All default installs share a 10-minute budget on each start, so a stalled registry cannot delay the add-on for long; defaults not reached are installed on the next start. With `PI_OFFLINE=1` set in `env_vars`, installs are skipped.
- The start log has a `Pi packages: ...` line listing what is installed.

## Folders and storage

| Path in the container | Access | What it is |
|---|---|---|
| `/homeassistant` | read-write | Your live Home Assistant configuration (`configuration.yaml`, `automations.yaml`, `scripts.yaml`, `scenes.yaml`, `packages/`, `blueprints/`, `custom_components/`, `secrets.yaml`, `.storage/`). Changes affect the running home. |
| `/addon_configs` | read-write | Configuration folders of **all** other add-ons (Zigbee2MQTT, Mosquitto, ESPHome, ...). |
| `/config` | read-write | This add-on's own editable agent-config folder (see below). On the host it is `/addon_configs/<repo>_paseo`, so File Editor, Samba and the Studio Code Server see it. |
| `/share` | read-write | The add-on shared folder — convenient for worktrees, exports and files to hand between add-ons. |
| `/ssl` | read-only | TLS certificates. Agents can inspect them, never change them. |
| `/media` | read-only | The HA media library. |
| `/backup` | read-only | HA backups. |
| `/data` | private | Add-on state: Paseo home (`/data/home/.paseo`), all agent credentials and sessions, installed agents (`/data/agents`), GitHub CLI login (`/data/home/.config/gh`), SSH keys and known hosts made in the add-on (`/data/home/.ssh`), Pi packages (`/data/home/.pi/agent/npm`) and the record of which defaults were offered (`/data/paseo-ha/pi-packages.offered`), skill-link manifest. Not shown by File Editor/Samba, but part of HA backups. |

## Editable agent configuration

`/config` is the folder you edit; every agent picks it up on the next start.

```
/config/
  AGENTS.md              your shared instructions for every agent
  skills/<name>/SKILL.md skills available to Pi, Claude Code, Codex and OpenCode
  claude/agents/         Claude Code subagents
  claude/commands/       Claude Code slash commands
  opencode/agents/       OpenCode agents
  opencode/plugins/      OpenCode plugins
  pi/extensions/         Pi extensions
  pi/prompts/            Pi prompts
  codex/prompts/         Codex prompts
  README.md              the same explanation, in the folder
```

- **Nothing is overwritten once it exists.** The folders and the two seed files are created
  on first start only.
- **Shared instructions:** edit `AGENTS.md`. On every start the add-on concatenates the
  bundled Home Assistant guidance with your `AGENTS.md` into each tool's own global file
  (`CLAUDE.md`, `AGENTS.md`, …). Those generated files live in `/data`, carry a
  "do not edit" header, and are rewritten on each start — your edits always go to
  `/config/AGENTS.md`.
- **Skills:** put a folder with a `SKILL.md` in `/config/skills/`. It is linked (not
  copied) into the skill locations the tools read. Bundled skills are linked first and
  yours second, so **a user skill named like a bundled one wins** — copy
  `/opt/paseo-ha/skills/home-assistant` to `/config/skills/home-assistant` and edit that to
  customise the HA guidance. If a skill name collides with one of Paseo's own built-in
  skills, the add-on warns in the log and skips it, because Paseo manages those entries.
- **Per-agent folders** above are directory symlinks into the tools' home folders. If a
  tool already has a real folder there, it is moved to
  `<folder>.paseo-ha-backup-<timestamp>` instead of being deleted; move your files into
  `/config` afterwards.

## What agents can do with Home Assistant

No token setup is needed — the Supervisor hands the add-on an access token and the add-on
exports it to the daemon and every agent:

- `SUPERVISOR_TOKEN`, `HASS_SERVER` (`http://supervisor/core`) and `HASS_TOKEN`.
- Core REST API: `http://supervisor/core/api/...` — check configuration, read states, call
  services, reload domains, read the error log.
- Core WebSocket API: `ws://supervisor/core/websocket` — registries, dashboards and other
  things that are not in YAML. The image ships a helper for it:
  `paseo-ha-ws '{"type":"config/entity_registry/list"}'`.
- The `ha` CLI (Supervisor access, `manager` role): `ha core check`, `ha core logs`,
  `ha core restart`, `ha apps logs <slug>` (`ha addons` still works as its deprecated
  alias), `ha backups new`, `ha supervisor logs`.
- Restarting Core does not restart this add-on, so an agent can restart HA and keep
  reading the log afterwards.

Agents run as root inside this container, and their file edits under `/homeassistant` are
live. Read [Security and trust model](#security-and-trust-model) before letting an agent
loose on your home.

## Home Assistant MCP tools

Home Assistant can publish its own MCP server ("Model Context Protocol Server"). When it
is enabled, the add-on detects it on start and wires it into Pi, Claude Code, Codex and
OpenCode automatically as an MCP server named `homeassistant` — no manual JSON editing.

To enable it in Home Assistant:

1. **Settings → Devices & Services → Add Integration**.
2. Search for **Model Context Protocol Server** and complete the setup.
3. Expose the entities agents should reach - the MCP server only sees entities marked as
   exposed in their entity settings.
4. Restart the add-on. The log states whether the endpoint was found.

The add-on probes `http://supervisor/core/api/mcp` and falls back to
`http://homeassistant:8123/api/mcp`, using `SUPERVISOR_TOKEN`. If the log says the token
was rejected (401/403), create a long-lived Home Assistant token and add it to `env_vars`
as `HA_MCP_TOKEN` — the agents' MCP entries then reference that variable instead.

When the integration is not enabled the add-on logs one informational line and agents start
normally — they still have the REST API, the WebSocket API and the `ha` CLI.

The generated MCP entries are merged into each tool's own config file and never replace it.
An existing `homeassistant` server entry that is not the add-on's is left alone, and the
token is referenced by environment variable name, so no secret is written to disk.

## Bundled guidance and the safe edit workflow

The image ships a `home-assistant` skill and a short set of global instructions for every
agent. They cover the folder layout, API and `ha` CLI recipes, and require this workflow
for any change:

1. Understand the current setup (including `!include` and `packages:`) and read real entity
   IDs from the API instead of guessing them.
2. Snapshot — commit if `git_snapshot` is on, otherwise suggest a backup for big changes.
3. Edit the narrowest file, keeping your style.
4. `check_config` (or `ha core check`) — must report valid.
5. Reload the narrowest domain (`automation.reload`, `template.reload`, …). Restart Core
   only when the change really needs it, and only after asking.
6. Verify via states and `ha core logs`.
7. Commit the result, or roll back and tell you what broke.

Hard rules the guidance imposes: never print or copy values from `secrets.yaml` or any
token (use `!secret`), never edit `/homeassistant/.storage/` while Core runs, never touch
the recorder database, and always ask before restarting Core or changing another add-on.

## Git snapshots and rollback

`git_snapshot: true` turns `/homeassistant` into a git repository the first time it is
enabled, so agent changes are reviewable and revertible:

- `git init -b main`, a local identity of `Paseo Agent <paseo-agent@homeassistant.local>`,
  and an initial commit.
- A `.gitignore` is written **only if none exists** and keeps `secrets.yaml`,
  `.storage/`, databases, logs, `.cloud/`, `deps/`, `tts/`, `__pycache__/`,
  `home-assistant.log*`, `.HA_VERSION` and `.ha_run.lock` out of git. It also excludes
  SSH keys: `.ssh/`, `id_rsa`, `id_ecdsa`, `id_ed25519` (and the `_sk` variants), `*.pem`
  and `*.key`. Public keys (`*.pub`) can still be committed.
- A `.gitignore` written by an earlier version of the add-on (it starts with the line
  `# Written by the Paseo add-on (git_snapshot)...`) gets the SSH rules appended once.
  Nothing else in it changes.
- **A repository you created is never modified.** If you already keep your config in git, the
  add-on only marks it as a `safe.directory` so root can operate on it, and leaves your
  history, ignores and remotes alone.
- **Tracked SSH keys are reported, not fixed.** On every start, if `.ssh/` or a private key
  file is tracked in `/homeassistant` (whoever created the repository), the log shows a
  warning naming the files. Untrack them yourself, then rotate the keys if the repository
  was ever pushed, because git history still contains them:

  ```sh
  git -C /homeassistant rm -r --cached .ssh
  git -C /homeassistant commit -m "Stop tracking SSH keys"
  ```
- Turning the option off does not delete `.git`.
- The bundled guidance tells agents to commit before and after each change with a
  descriptive message, so you can review `git -C /homeassistant log` in a Paseo terminal.

Roll back a bad change:

```sh
git -C /homeassistant revert --no-edit HEAD    # undo the last commit
# or, for an uncommitted mess:
git -C /homeassistant checkout -- automations.yaml
```

**Take a backup first.** A git snapshot is not a backup: it lives in the same folder it
protects, and it is not a Home Assistant backup. Before a significant change — or whenever
`git_snapshot` is off — create one from a Paseo terminal with `ha backups new`, or use
**Settings → System → Backups**. Restoring a backup is the reliable way out of a change you
cannot revert.

## Security and trust model

Read this section before you enable the add-on. It is what makes agents useful, and what
makes them dangerous.

- **Agents run as root** inside the add-on container, and **read-write mount** the Home
  Assistant configuration, all other add-ons' configuration folders and `/share`. A change
  an agent makes is a change to your live home, made with the permissions of the HA system
  user. (Root is used because the mapped HA folders are root-owned; a non-root add-on user
  could not write them without changing ownership of your config.)
- **Agents hold a Home Assistant Core token and Supervisor `manager` access.** With it they
  can read every entity state, call any service, check and reload configuration, read Core
  and add-on logs, restart Home Assistant Core, and manage other add-ons. `manager` does not
  include host/OS operations (that would be `admin`, which this add-on does not request).
- **This lowers the add-on's security rating.** HA shows it as a higher-privilege add-on;
  that is accurate and intentional. It is why the guidance, the ask-before-restart rule and
  git snapshots exist.
- **Whoever can open the sidebar panel can drive the agents.** Ingress is authenticated by
  Home Assistant only: any HA user with access to the panel gets full control of Paseo, and
  therefore of everything listed above. Restrict the panel to the users who should
  configure HA.
- **Panel content is served from your HA origin.** Like every ingress add-on, HTML that
  Paseo renders (agent previews, dashboards) runs inside your HA origin. Treat untrusted
  content pasted into a prompt as you would in any other ingress add-on.
- **Direct-port access needs a password.** With no password the daemon stays on loopback
  even if you map the port. The daemon's own traffic on the published port is plain HTTP —
  use it on a trusted LAN or in front of TLS termination you control, or prefer the relay.
- **Values in `env_vars` are secrets in `/data`**, exported into every agent's environment.
  They are never logged, but any agent (and anything it prints from the environment) can
  read them.
- **Git credentials are shared by every agent.** A GitHub CLI login, a `GH_TOKEN` and any
  SSH key the add-on finds (including those in `/homeassistant/.ssh` and `/share/.ssh`) can
  be used by any agent session to read and push to every repository they reach. A full
  `gh auth login` reaches all of your repositories. Prefer a fine-grained token or a
  per-repository deploy key.
- **Prompt injection is the real risk.** Agents read files that external systems can
  influence (logs, webhooks, device payloads). The mitigations are narrow: read-only
  `/ssl`, `/media`, `/backup`; the ask-before-restart and ask-before-touching-other-addons
  rules; and, for anything serious, `git_snapshot` plus a backup.

Recommendations: keep a current HA backup, enable `git_snapshot`, give the panel only to
people you trust with your home, and review agent commits.

## Supported architectures

`amd64` and `aarch64` images are built from Home Assistant base images and
published to GHCR for every release, so installs pull instead of build.

- `armv7` and `i386` (32-bit) are not supported. Home Assistant deprecated 32-bit systems in
  2025 and dropped them from Core 2025.12 and Home Assistant OS 17. A Raspberry Pi 3 or 4
  needs the 64-bit Home Assistant OS image (`aarch64`).

## Troubleshooting

Open the add-on **Log** tab. The daemon's own output is there too.

| Log line | Meaning |
|---|---|
| `Port 6767 is mapped but no password is set; the daemon stays loopback-only` | Set `password` to enable direct access, or unmap the port. |
| `A password is set but port 6767 is not mapped...` | Harmless: the password only applies to the direct port. Ingress never asks for it. |
| `Removed the daemon password set in the Paseo app...` | A password set in Paseo (Settings → Devices or `paseo daemon set-password`) was removed so the sidebar keeps working without one. Use the add-on's `password` option for direct access. |
| `Turned off access control set in the Paseo app...` | Access control (Settings → Access or `paseo access enable`) was turned off so the sidebar keeps working without an invite. Use the add-on's `password` option for direct access. |
| `Voice mode is unavailable: OpenAI retired its hosted text-to-speech...` | `voice_mode` with `speech_provider: openai` but no OpenAI-compatible speech server: add `OPENAI_TTS_BASE_URL` and `OPENAI_TTS_API_KEY` to `env_vars`, or set the server in Paseo's voice settings (see [Voice and dictation](#voice-and-dictation)). Dictation still works. |
| `...the speech server saved in Paseo's voice settings is not an OpenAI-compatible server...` | A server URL saved in Paseo's voice settings is used instead of `env_vars`, and it points at `api.openai.com` (or is not an http(s) URL). Replace or clear it in Paseo's voice settings. |
| `Local speech engine (sherpa-onnx-node) cannot load on this platform` | Dictation and voice mode were turned off and nothing was downloaded. Use `speech_provider: openai` with `OPENAI_API_KEY` in `env_vars`. |
| `Provider <id> could not be installed or does not run on <arch>` | That provider is disabled in Paseo and retried on the next start. Pi and the other providers still work. For `muse`, `antigravity`, `fx`, `goose`, `hermes` and `mistral-vibe` this can also mean the vendor's installer could not be downloaded, or (Hermes) did not finish within 30 minutes. |
| `Provider <id> has no build for <arch> that runs on this image (only for <arches>)` | That vendor publishes no build of its CLI for this machine's architecture that runs on the add-on's Alpine image (Mistral Vibe: amd64 only). Nothing is downloaded and the provider stays disabled; remove it from `providers` to silence the warning. |
| `Provider <id> is not installed and the npm registry could not be reached` | The add-on has no network access to npm. That provider stays disabled until a start that can reach `registry.npmjs.org`. |
| `Could not check for a newer <id>; keeping the installed version` | Harmless: the registry was unreachable, so the installed version is used. |
| `Provider <id> <package>@<version> could not be installed or does not run on <arch>; rolling back` | A new release is broken here. The previous version was restored and that release is skipped from now on. |
| `The Hermes gateway stopped on a configuration error` | Hermes refused its configuration (for example a messaging-platform token set up with `hermes gateway setup`). Hermes agents cannot start until it is fixed: see `/data/home/.hermes/logs/errors.log`, fix it with `hermes setup` or `hermes config` in a terminal, then restart the add-on. |
| `The Hermes gateway exited with code <n>; restarting it` | The gateway crashed and is restarted after a short pause. If it repeats, see `/data/home/.hermes/logs/gateway.log` and `errors.log`. |
| `Unknown provider '<name>' in providers option` | The value is ignored. Use one of `claude`, `codex`, `copilot`, `opencode`, `pi`, `omp`, `muse`, `antigravity`, `fx`, `goose`, `hermes`, `mistral-vibe`. |
| `Skill '<name>' ... has the same name as a Paseo built-in skill; skipped` | Rename your skill folder so Paseo's own skill sync cannot conflict. |
| `Moved existing <dir> to <dir>.paseo-ha-backup-...` | A real tool folder was in the way of a `/config` link. Move your files into `/config` and delete the backup. |
| `SUPERVISOR_TOKEN is not set` | The container is not running under the Supervisor (e.g. a plain `docker run`). API access is unavailable. |

If the panel stays on **Reconnecting to host** after a reinstall or restore, reload the
browser tab once. The panel replaces a host it remembers under an older server ID when it
loads. The Paseo desktop and mobile apps don't do this. If their server ID changed, remove
the host there and add or pair it again.

If the panel opens to a blank page: check the Log tab for a failed `init-paseo` or nginx
render, then restart the add-on. If the daemon is healthy but the panel stays blank, reload
the browser tab; if it still fails, restart Home Assistant Core, which owns the ingress
session.

## Known limitations

- **Sidebar icon:** Home Assistant only accepts Material Design Icons for sidebar panels,
  so the entry uses `mdi:robot-outline` rather than the Paseo logo. The store icon and
  logo do use Paseo's.
- **The ingress adapter is coupled to Paseo internals.** It prefixes root-absolute asset
  paths, the `/ws` WebSocket and the daemon's connection hint at request time (nginx
  `sub_filter` plus a small browser shim). A Paseo version bump can change those internals;
  releases are gated by a smoke test that checks asset rewriting, the health endpoint and a
  WebSocket upgrade, but a new Paseo release can still need the rules updated. Bumps are
  documented in the repository README.
- **Tested flows:** the sidebar UI was click-tested behind a mock Ingress (boot and auto-connect, deep-link reload, Settings, new workspace, terminal with live output, file explorer and opening a file, file download link). Anything not in that list is untested under Ingress; if a link or request escapes the Ingress path, the direct port still works.
- **PWA installation from the panel is not a supported path.** The manifest's `start_url` is
  prefixed for ingress, but its `scope` stays `/`, so installing Paseo as a standalone app
  from inside Home Assistant is not expected to behave.
- **Paseo's Pair-device and share links do not point at the ingress URL**, so the mobile and
  desktop apps connect through the relay or the direct port rather than through the sidebar
  panel.
- **Two Paseo add-ons on one Home Assistant share the panel's host entry.** Both panels
  connect through the same HA address. Each one replaces the other's entry when it opens,
  so switching between them reconnects from scratch each time.
- **The first start needs internet access.** No agent is in the image, so a fresh install
  that can't reach the npm registry starts with every provider disabled (the log says so)
  and installs them on a later start.
- **New agent releases arrive on restart, untested.** Agents follow their latest stable
  release, not a version tested with this add-on, so a release that installs and starts but
  misbehaves with the bundled Paseo reaches you on your next restart. Report it; an add-on
  update can hold that agent at the previous version.
- **Oh My Pi (`omp`) does not run on the Alpine (musl) images.** Its native add-on is
  published for glibc only (the aarch64 package has no musl build either) and refuses to
  load on musl, even with `gcompat` (checked on amd64). Selecting `omp`
  is safe: the install is attempted, the failure is logged and Oh My Pi stays disabled.
- **Claude Code refuses `--dangerously-skip-permissions` when run as root**, so its
  permission prompts stay on. Approve them interactively, or use Pi.
- **No multi-user isolation.** Everyone using the panel shares one Paseo daemon, one set of
  agents, one workspace and one set of credentials.
- **Local speech is unavailable on the Alpine (musl) images** where the prebuilt ONNX
  runtime cannot load; use `speech_provider: openai`.
- **Muse Code, Antigravity, fx, goose, Hermes and Mistral Vibe get no Home Assistant setup from the add-on.** The
  bundled HA skill, the agent instructions (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, …)
  and the Home Assistant MCP server are written in each CLI's own configuration format, and
  the add-on does not know those six. Agents on `muse`, `antigravity`, `fx`, `goose`, `hermes` or `mistral-vibe` therefore start without
  the bundled HA guidance and without the HA MCP tools; they can still use the `ha` CLI and
  the `SUPERVISOR_TOKEN` in the terminal. Wiring them needs its own change.
- **Backups of `/data` are large** once speech models and agent CLIs are installed (Hermes
  alone adds about 2 GB); a
  restore re-downloads nothing, but plan for the size.

## See also

- Source, issues and releases: <https://github.com/farajfarook/paseo-ha-addon>
- Paseo: <https://paseo.sh>
- Pi coding agent: <https://www.npmjs.com/package/@earendil-works/pi-coding-agent>

Paseo is © the Paseo authors, Apache-2.0. This add-on is not affiliated with or endorsed by
the Paseo project.

[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
[amd64-shield]: https://img.shields.io/badge/amd64-yes-green.svg
