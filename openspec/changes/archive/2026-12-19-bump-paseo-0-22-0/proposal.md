## Why

Paseo 0.22.0 is out (stable, npm `latest`, tag `v0.22.0`), a minor release. Highlights: workspaces without a project (**No project** in the sidebar), an optional external MCP server that lets outside MCP clients use Paseo's tools with per-app tokens or OAuth (off by default), safer archive checks, faster daemon startup and Git refreshes, private local daemon IPC (the local CLI talks to the daemon over a private Unix socket instead of a token file), Paseo tools registered natively for Pi agents, and many fixes for Claude Code, Codex, Pi, Oh My Pi, OpenCode, Antigravity and Muse. The add-on bundles Paseo 0.21.6, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.108.0 are already the latest releases. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.22.0 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.22.0-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.22.0** with its user-visible highlights, what the new local IPC and external MCP server mean inside the add-on, and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --check 0.22.0`: all ingress anchors present. `--diff 0.21.6 0.22.0`: one count moved, `bundle: "/_expo/` 12 → 16, plus the `__common-<hash>.js` name in `index.html`. Cause: more code splitting. The entry bundle's Metro `paths` map gains `content`, `diff-panel-content`, `settings-screen` and a third `index-<hash>.js` lazy chunk, each on its own line; every new path is a `"/_expo/static/js/web/...` literal that nginx's existing `"/_expo/` `sub_filter` prefixes. Proof through the ingress suite's mock HA ingress (kept with `INGRESS_KEEP=1`): the entry bundle lists 26 `"/api/hassio_ingress/test/_expo/..."` chunk paths and no unprefixed `"/_expo/` or `"/assets/` literal; all 26 chunks plus `__expo-metro-runtime` and `__common` load (200, `application/javascript`) and none contains an unprefixed literal. The ingress browser suite passes (14/14).
- `dist/server/server/web-ui.js` only adds `/_internal` to the paths the SPA fallback never serves. `/_internal/mcp/agents` is the renamed loopback endpoint Paseo's own agents use (was `/mcp/agents` on the internal listener); the web UI never requests it, so `shim.js` (which prefixes `/api`, `/mcp`, `/public`, `/ws`) and nginx need no change.
- `check-providers.sh 0.22.0`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `PASEO_*` names the server reads: `PASEO_MCP_PATHNAME` became `PASEO_MCP_PATHNAMES`, plus `PASEO_MCP_TOKEN`, `PASEO_TOOL_NAMESPACE` and `PASEO_INJECTED_COMMAND_LINE_CONFIG`; the add-on sets none of them, and every non-`PASEO_HA_` name it sets is still read. `@getpaseo/cli` 0.21.6 → 0.22.0: `daemon set-password` is now registered lazily (still present, `--remove` works), `worktree create --isolation` gains `managed`, `attach` gains streaming; `paseo daemon run/stop/status/config`, `paseo project` and `paseo provider ls` are unchanged.
- Private local daemon IPC: the daemon now binds an owner socket at `$XDG_RUNTIME_DIR/paseo` or `/tmp/paseo-<uid>/owner-<hash>.sock` and the local CLI uses it; localhost TCP connections to a password-protected daemon now need the password. The add-on sets neither `XDG_RUNTIME_DIR` nor `TMPDIR`, so the daemon, the init scripts, terminals and agents all resolve the same socket. Checked in the built image with `password` set and the direct port mapped: the init scripts register and rename the Home Assistant project over the socket (`peer: local_ipc`), `paseo project ls` and `paseo daemon status` work without `PASEO_PASSWORD`, `/api/status` over TCP is 401 without and 200 with the password, and nginx keeps authenticating the ingress upstream with the password (direct-port suite).
- External MCP server (`daemon.mcpServer`, off by default): `/mcp`, OAuth discovery and `/oauth/*` are mounted before the daemon password check and use their own auth. The add-on does not set `daemon.mcpServer`; outside clients cannot reach it through the Home Assistant sidebar (HA ingress needs an HA login), only through the direct port, which the add-on enables only with a password.
- Release notes: one breaking entry (`notifyOnFinish` on the Paseo MCP tools `create_agent`/`send_agent_prompt` replaced by agent subscriptions); the add-on's bundled agent guidance and skills do not use these tools (`grep -rn notifyOnFinish paseo/` is empty), and agents read the tool list and its options from the daemon's MCP server at run time, so they see the new options. Three `Changed` entries (timeline turns, `--separate-git-dir` repos, MCP notification guidance) do not touch anything the add-on sets. No removed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.22.0-1`.
