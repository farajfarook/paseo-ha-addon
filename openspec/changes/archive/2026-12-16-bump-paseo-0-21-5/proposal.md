## Why

Paseo 0.21.5 is out (stable, npm `latest`, tag `v0.21.5`). It is a bug-fix release: tall agent question cards scroll internally with **Dismiss** and **Submit** pinned, notices or plugin items arriving mid-stream no longer split a streamed assistant reply, Claude Code sessions start on older or org-managed Claude Code binaries (< 2.1.326) by running Paseo's built-in tools in-process and skipping configured external MCP servers with a warning, OMP agents no longer exit mid-turn during long streamed replies, closing an idle OMP session no longer stops the shared OMP daemon, plugin copy buttons work on web UIs served over plain HTTP, the **Installed** plugins tab shows localized descriptions, and the withdrawn Agoragentic entry is removed from **Add provider**. The add-on bundles Paseo 0.21.4, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.107.0 are already the latest releases. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.21.5 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.21.5-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.21.5** with its user-visible highlights and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.21.4 0.21.5`: anchors unchanged (only the entry bundle `index-<hash>.js` name in `index.html` moved; the `__expo-metro-runtime` and `__common` chunks are unchanged). `--check 0.21.5`: all ingress anchors present.
- `check-providers.sh 0.21.5`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.21.4 → 0.21.5: `dist/server/server/web-ui.js` is byte-identical and the `PASEO_*` names the server reads are identical. Server changes are in the agent manager, the Paseo MCP server, the Claude provider (in-process Paseo tools, older-binary MCP handling), the JSONL RPC process and OMP provider (delta-only message updates, shared daemon lifetime), the timeline projection and SQLite backend, and `tree-kill` (a new opt-in `gracefulSignalScope: "process"`). `@getpaseo/cli` 0.21.4 → 0.21.5: the command and option surface is identical, so `paseo daemon run/stop/restart/status/config/set-password`, `paseo project` and `paseo provider ls` are unchanged.
- Claude Code MCP: the "skipping configured external MCP servers" path applies only to Claude Code binaries older than 2.1.326 and only to MCP servers Paseo passes in the initialize request. The add-on installs the latest stable Claude Code on start (no `PACKAGE_HOLD`; npm `latest` is 2.1.348 at release) and registers its Home Assistant MCP server in Claude Code's own `.claude.json` (`45-ha-mcp.sh`), which Claude Code reads itself, so the add-on's specified behaviour is unchanged.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.5-1`.
