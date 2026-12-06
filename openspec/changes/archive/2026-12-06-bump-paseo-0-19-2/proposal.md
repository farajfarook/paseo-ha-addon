## Why

Paseo 0.19.2 is out (stable, npm `latest`, tag `v0.19.2`). It is a patch release with three fixes: Codex skills and OpenCode v2 skills picked inline, with attachments, or while a turn is running now load (OpenCode sent them as literal `/skill` text), and Desktop image attachments no longer disappear across windows, tab switches and queued follow-up sends. The add-on bundles Paseo 0.19.1, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.106.1 are already the latest releases. Pi 1.8.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.19.2 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.19.2-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.19.2** with its user-visible fixes and the Pi release current at release time (**1.8.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.19.1 0.19.2`: anchors unchanged. `--check 0.19.2`: all ingress anchors present.
- `check-providers.sh 0.19.2`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.19.1 → 0.19.2: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` changes only the entry bundle hash. The set of `PASEO_*` names the server reads is identical. Server changes are confined to the Codex app-server provider (new `skill-mentions` module) and the OpenCode v2 provider (`turns`, new `prompt-input` module), plus package metadata; no HTTP route, port, config key or `/ws` handling the add-on relies on changes.
- `@getpaseo/cli` 0.19.1 → 0.19.2: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed or `### Notes` entries; three fixes only.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.19.2-1`.
