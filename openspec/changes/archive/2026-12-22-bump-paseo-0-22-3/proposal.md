## Why

Paseo 0.22.3 is out (stable, npm `latest`, tag `v0.22.3`). It adds Claude Opus 5.6 (the new default, with fast mode) and Claude Sonnet 5.6 to the built-in Claude catalog on Claude Code 2.1.354 or later, marking Opus 5.5 and Sonnet 5.5 as previous releases; custom Claude models with unrecognized minor versions (such as `claude-opus-5-6`) no longer revert to the major model label in the composer after a turn; and Mistral Vibe accounts signed in with OIDC and `VIBE_TOKEN_STORE=file` now show up in Usage. The Claude Agent SDK moves from 0.3.326 to 0.3.354. The add-on bundles Paseo 0.22.2, so users only get these once the pin moves. Pi 1.11.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.22.3 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.22.3-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.22.3** with its user-visible changes and the Pi release current at release time (**1.11.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.22.2 0.22.3`: anchors unchanged. `--check 0.22.3`: all ingress anchors present.
- `check-providers.sh 0.22.3`: the providers option matches (hoplite excluded). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.22.2 → 0.22.3: only the Claude provider (`model-manifest`, one error-message pattern in `agent.js` that now also recognises "too old to read MCP servers over stdin"), the Mistral Vibe plugin's usage source (`index.server.ts`, `usage.ts`, `shared/input.ts`, new `server/credentials.ts`: OIDC/file token store discovery), the built-in plugins' `package.json`, the web UI entry bundle (new hash) and `index.html` (that hash only) change. `dist/server/server/web-ui.js` is byte-identical and the set of `PASEO_*` names the server reads is identical. The add-on only enables Mistral Vibe and installs its CLI; it sets no `VIBE_*` variables, so the usage-source change passes through.
- `@getpaseo/cli` 0.22.2 → 0.22.3: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, `### Notes` or `### Security` entries; the one `Changed` entry is the Claude Agent SDK update. The new Claude models need Claude Code 2.1.354 or later: `20-providers.sh` has no `PACKAGE_HOLD` and installs the latest stable Claude Code on start (2.1.355 on npm at release time).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.22.3-1`.
