## Why

Paseo 0.19.3 is out (stable, npm `latest`, tag `v0.19.3`). It is a patch release with one fix: two agents that each wait for the other to finish no longer keep waking each other with finish notifications. The add-on bundles Paseo 0.19.2, so users only get this once the pin moves.

`ha` 6.1.1 and `gh` 2.106.1 are already the latest releases. Pi 1.8.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.19.3 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.19.3-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.19.3** with its user-visible fix and the Pi release current at release time (**1.8.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.19.2 0.19.3`: anchors unchanged. `--check 0.19.3`: all ingress anchors present.
- `check-providers.sh 0.19.3`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.19.2 → 0.19.3: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` changes only the entry bundle hash. The set of `PASEO_*` names the server reads is identical. Server changes are confined to the agent manager, agent run state, agent messages and finish subscriptions (the fix), plus package metadata; no HTTP route, port, config key or `/ws` handling the add-on relies on changes.
- `@getpaseo/cli` 0.19.2 → 0.19.3: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed or `### Notes` entries; one fix only.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.19.3-1`.
