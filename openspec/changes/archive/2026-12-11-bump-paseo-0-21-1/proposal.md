## Why

Paseo 0.21.1 is out (stable, npm `latest`, tag `v0.21.1`). It follows the 0.21.0 minor release: a redesigned mobile sidebar and calmer desktop layout, a Waiting status and heartbeat counts, cross-workspace subagent status, archived workspaces and agents in the sidebar instead of the retired History page, tool policies on every agent provider, required daemon plugins, a new Nikus dark theme, security hardening (per-agent MCP capability tokens, local credentials only on direct loopback and IPC connections) and many fixes. 0.21.1 fixes the desktop app and local CLI rejecting the daemon password when `daemon.listen` uses a non-loopback primary address. The add-on bundles Paseo 0.20.3, so users only get these once the pin moves.

`gh` 2.107.0 is out (SHA-256 repositories, `gh pr review --attach`, two fixes); the add-on bundles 2.106.1. `ha` 6.1.1 is already the latest release. Pi 1.9.1 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.21.1 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; pin `gh` 2.107.0 (`GH_CLI_VERSION`); add-on version `0.21.1-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.21.1** and `gh` **2.107.0** with their user-visible highlights (including where archived workspaces and agents went now that the History page is gone) and the Pi release current at release time (**1.9.1**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.20.3 0.21.1`: every anchor count is unchanged; the only moved line is the exact root-absolute string list, where the `__common-<hash>.js` chunk in `index.html` got a new content hash. It keeps the `"/_expo/static/js/web/` prefix that nginx's `"/_expo/` `sub_filter` rewrites, so the ingress adapter is unaffected. `--check 0.21.1`: all ingress anchors present.
- `check-providers.sh 0.21.1`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.20.3 → 0.21.1: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` differs only in chunk hashes. The `PASEO_*` names the server package reads only gain three web-UI layout constants (`PASEO_LOCKUP_*`); every name the add-on sets is still read. The config schema only gains an optional `required` flag on plugin entries; `agents.providers` and `worktrees.root`, which the add-on writes, are unchanged.
- Auth changes reviewed against the add-on: the Agent MCP endpoint (`/mcp/agents`) now fails closed and accepts per-agent capability tokens, the daemon's `local-credential` or the daemon password. The daemon injects those tokens into the agents it starts, and the add-on does not configure that endpoint itself. Local credentials are now accepted only on direct loopback and IPC connections; the add-on's own CLI calls (`paseo-ha-bootstrap`, `paseo daemon config`, agents running `paseo` in the container) are local. Checked in the built image with a password and the direct port (daemon listening on `0.0.0.0:6767`, the case 0.21.1 fixes): the bootstrap registered the Home Assistant project and `paseo project ls`/`paseo daemon status` work from a shell without `PASEO_PASSWORD`. nginx authenticates ingress traffic with the add-on's password, so the sidebar does not depend on local credentials.
- `@getpaseo/cli` 0.20.3 → 0.21.1: commands and options only gain `plugin require`/`unrequire`, `--offline` and `--server-only`, so `paseo daemon run/stop/restart/status/config/set-password`, `paseo project` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed or `### Notes` entries. The one `Changed` entry (the global History page is replaced by the sidebar Archived section and workspace-scoped Archived agents; legacy `/sessions` links redirect) is an upstream UI change; the add-on's docs do not mention the History page, and the CHANGELOG tells users where archived items went. The ingress browser suite is run because the desktop layout and the start screen changed.
- `gh` 2.107.0 release notes: new `--hash-algorithm` and `--attach` flags, a `pr diff` separator fix and a token-refresh storage check; `gh auth git-credential` and `gh config get`, which the add-on uses, are unchanged.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.1-1`.
