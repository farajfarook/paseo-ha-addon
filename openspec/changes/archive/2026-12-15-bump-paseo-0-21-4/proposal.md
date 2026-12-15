## Why

Paseo 0.21.4 is out (stable, npm `latest`, tag `v0.21.4`). It is a bug-fix release: prompts to agents with long histories no longer stall for seconds, cleared or stale provider options no longer block provider switches in existing chats, web chats no longer jump when returning to a hidden tab, closing a tab in a split pane keeps focus in that pane, Codex lists models past the first page, Pi no longer drops prompts sent during `/compact`, the Antigravity provider recovers from a failed version check without a daemon restart, GitHub pull request watches report passing checks and merge-queue removals, and daemon stops and updates also end live terminal workers whose socket refuses connections. MCP-enabled Pi sessions start in a single launch. The add-on bundles Paseo 0.21.3, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.107.0 are already the latest releases. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.21.4 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.21.4-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.21.4** with its user-visible highlights and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.21.3 0.21.4`: anchors unchanged (only the entry bundle `index-<hash>.js` name in `index.html` moved; the `__expo-metro-runtime` and `__common` chunks are unchanged). `--check 0.21.4`: all ingress anchors present.
- `check-providers.sh 0.21.4`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.21.3 → 0.21.4: `dist/server/server/web-ui.js` is byte-identical and the `PASEO_*` names the server reads are identical. Server changes are in the agent manager, agent messages and finish subscriptions, agent storage and archive, the Claude, Codex (model paging) and Pi providers, the schedule store, change-request watches, workspace labels, the Antigravity plugin (version-check cache, late load replay) and the terminal worker reaper. `@getpaseo/cli` 0.21.3 → 0.21.4: the command and option surface is identical, so `paseo daemon run/stop/restart/status/config/set-password`, `paseo project` and `paseo provider ls` are unchanged.
- Terminal workers: the reaper runs on a kill intent (`paseo daemon stop --force`, which the add-on's `run` script uses only for a leftover running daemon) and at daemon startup for every worker record the daemon cannot adopt. 0.21.4 changes how a live worker whose socket refuses connections is classified: 0.21.3 treated it as gone, so startup reaped its terminal programs (SIGKILL by birth time) but left the worker process running; 0.21.4 inspects it with `ps` (`procps-ng` is in the image), classifies it `stranded` when its command line carries the worker marker, and ends the worker process too. Such a worker was not adoptable in either version (the daemon reaches a worker only through its socket), so its terminals were already lost; 0.21.4 only stops leaking the worker process. A supported restart or crash does not produce this case: the worker survives with its socket still accepting and is adopted, which is the case the `agent-runtime` requirement "Terminal programs survive daemon restarts" specifies. The smoke suite's check f) proves it on the built 0.21.4 image (a terminal program keeps running and is listed with its output after `paseo daemon restart` and after a SIGKILL crash of supervisor and daemon). The add-on's specified behaviour is unchanged.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.4-1`.
