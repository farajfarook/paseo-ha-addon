## Why

Paseo 0.19.1 is out (stable, npm `latest`, tag `v0.19.1`). It is a patch release for agent-to-agent messaging: messages agents send each other and subagent finish notifications now default to `steer` (falling back to `queue` on providers that cannot steer mid-turn) instead of interrupting the active turn, and it fixes direct `steer`/`interrupt` prompts clearing queued messages, queued batches being dropped after transient dispatch errors or run-start timeouts, and parent agents missing the completion notice when Claude runs a queued steer as a separate turn. The add-on bundles Paseo 0.19.0, so users only get these once the pin moves.

`ha` 6.1.1 (the REPL no longer offers `repl` inside itself) and `gh` 2.106.1 (credential storage and token refresh warnings, `gh skill` WordPress Studio support, Event Streams hint fixes) are out too and ride along. Pi 1.8.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.19.1 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; `HA_CLI_VERSION` 6.1.1 and `GH_CLI_VERSION` 2.106.1 in both files; add-on version `0.19.1-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.19.1** with its user-visible highlights, the `ha`/`gh` updates, and the Pi release current at release time (**1.8.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.19.0 0.19.1`: anchors unchanged. `--check 0.19.1`: all ingress anchors present.
- `check-providers.sh 0.19.1`: built-in `claude codex copilot omp opencode pi`, plugin `antigravity fx goose hermes hoplite muse`, hoplite excluded; the providers option matches. The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.19.0 → 0.19.1: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` changes only the entry bundle hash. The set of `PASEO_*` names the server reads is identical. Server changes are confined to agent messaging (agent manager, `agent-messages/*`, finish subscriptions, agent prompt, Paseo tools, Claude provider, timeline history), `session.js` and one added field (`replaceRunning`) in a batch passed by `websocket-server.js`; no HTTP route, port, config key or `/ws` handling the add-on relies on changes.
- `@getpaseo/cli` 0.19.0 → 0.19.1: chunks re-hashed; the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed or `### Notes` entries; the one `Changed` entry (steer default for agent messages) does not touch anything the add-on configures (`grep -rniE 'steer|queue' paseo/rootfs paseo/Dockerfile` finds nothing).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.19.1-1`.
