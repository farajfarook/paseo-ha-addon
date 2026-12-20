## Why

Paseo 0.22.1 is out (stable, npm `latest`, tag `v0.22.1`). It is a bug-fix release: the Antigravity provider connection no longer closes (interrupting every Antigravity agent) when a session with nested subagents is resumed or a subagent is closed while its own subagent is still being discovered; chats no longer jump to an older turn when switching to a cached chat that is more than one page behind; iOS and Android chats no longer flash blank messages or a blank viewport; and plugins type-checking against `@getpaseo/plugin`/`@getpaseo/protocol` no longer fail on `zod-aot`. The add-on bundles Paseo 0.22.0, so users only get these once the pin moves.

`ha` 6.2.0 rides along: `ha backups freeze`/`thaw` use the 10-minute container operation timeout instead of the 30-second default (home-assistant/cli#703), and `--wifi-auth`/`--wifi-psk` help and shell completion mention `sae` for WPA3-Personal (home-assistant/cli#701). Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.22.1 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; `HA_CLI_VERSION` 6.2.0 in both files; add-on version `0.22.1-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.22.1** with its user-visible fixes, the `ha` 6.2.0 changes, and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.22.0 0.22.1`: anchors unchanged. `--check 0.22.1`: all ingress anchors present.
- `check-providers.sh 0.22.1`: built-in `claude codex copilot omp opencode pi`, plugin `antigravity fx goose hermes hoplite muse`, hoplite excluded; the providers option matches. The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.22.0 → 0.22.1: only the Antigravity plugin's `subagents.ts`/`subagent-transcript.ts`, the built-in plugins' `package.json`, the web UI entry bundle (new hash) and `index.html` (that hash only) change. `dist/server/server/web-ui.js` is byte-identical and the set of `PASEO_*` names the server reads is identical. The add-on only enables Antigravity (`agents.providers.antigravity`) and installs its vendor CLI, so the plugin fix passes through.
- `@getpaseo/cli` 0.22.0 → 0.22.1: chunks re-hashed; the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.
- `ha` 6.2.0: the add-on uses `ha` only through the bundled agent guidance; neither change touches it (`grep -rniE 'freeze|thaw|wifi' paseo/rootfs paseo/DOCS.md` finds nothing). The major version is unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.22.1-1`.
