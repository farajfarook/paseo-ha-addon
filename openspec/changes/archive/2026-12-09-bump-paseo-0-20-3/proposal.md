## Why

Paseo 0.20.3 is out (stable, npm `latest`, tag `v0.20.3`). It is a patch release: pinnable usage balances in the sidebar, the MCP server and tool name on MCP tool calls and approval cards, and about 25 fixes (Codex Stop handling, OpenCode v2 `ask` permission rules for Paseo tools, workspace navigation, OpenAI-compatible TTS playback at other sample rates, and more). The add-on bundles Paseo 0.20.2, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.106.1 are already the latest releases. Pi 1.8.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.20.3 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.20.3-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.20.3** with its user-visible highlights and the Pi release current at release time (**1.8.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.20.2 0.20.3`: every anchor count is unchanged; the only moved line is the exact root-absolute string list, where the `__common-<hash>.js` chunk in `index.html` got a new content hash. It keeps the `"/_expo/static/js/web/` prefix that nginx's `"/_expo/` `sub_filter` rewrites, so the ingress adapter is unaffected. `--check 0.20.3`: all ingress anchors present.
- `check-providers.sh 0.20.3`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.20.2 → 0.20.3: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` differs only in chunk hashes. The set of `PASEO_*` names the server reads is identical. Server changes are in agent providers (Claude, Codex, OMP, OpenCode, ACP), the agent manager and discovery projections for the MCP tools, plugins and usage sources, worktrees, the file explorer, the terminal worker's path check (case-sensitive on Linux) and a new `discoveryQuery` server capability; no HTTP route, port, config key, auth or `/ws` handling the add-on relies on changes.
- `@getpaseo/cli` 0.20.2 → 0.20.3: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed or `### Notes` entries. The two `Changed` entries (sidebar opens a workspace on mouse press; `list_agents`/`list_workspaces` MCP tools return short results, new `inspect_workspace`) do not touch anything the add-on configures or uses.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.20.3-1`.
