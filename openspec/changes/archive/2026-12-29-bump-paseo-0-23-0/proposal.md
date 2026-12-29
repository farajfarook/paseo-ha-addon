## Why

Paseo 0.23.0 is out (stable, npm `latest`, tag `v0.23.0`), a minor release: multiple Claude/Codex accounts per provider, experimental multiplayer hosts (invites, owner and collaborator roles, access control), daemon state in SQLite (`node:sqlite`) with paged timelines, terminals on `libghostty-vt` (WebAssembly) as the only engine, offline-first dictation, one Plugins screen across hosts, composer photos on iOS/Android and many fixes. The add-on bundles Paseo 0.22.4, so users only get these once the pin moves. Pi 1.12.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.23.0 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.23.0-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.23.0** with its user-visible changes, the downgrade hint, the push-notification note and the Pi release current at release time (**1.12.0**).

The bump itself does not change the add-on's specified behaviour (AGENTS.md Rule 1.4). Two companion changes in the same PR adapt the add-on to 0.23.0: `own-access-control` (access control would lock the sidebar) and `warn-openai-tts-retired` (OpenAI voice mode needs a compatible TTS server). Checks:

- `paseo-anchors.sh --diff 0.22.4 0.23.0`: one count moved, `bundle: "/_expo/` 16 → 17, plus the new `__common-<hash>.js` string in `index.html`. That is one more lazy chunk in the entry bundle's Metro `paths` map; it keeps the root-absolute `"/_expo/` prefix that nginx's `sub_filter` rewrites. All 32 chunk, stylesheet and asset URLs in `index.html` and the entry bundle load prefixed (200) through the mock ingress (ingress suite kept with `INGRESS_KEEP=1`), and none of the scripts contains an unprefixed `"/_expo/` or `"/assets/` literal, and the ingress browser suite runs on this PR. `--check 0.23.0`: all ingress anchors present.
- `check-providers.sh 0.23.0`: the providers option matches (hoplite excluded); the built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.22.4 → 0.23.0: `dist/server/server/web-ui.js` is byte-identical. `PASEO_*` names: `PASEO_AGENT_STREAM_PERF_E` removed and `PASEO_INTERNAL_DEFAULT_UV_THREADPOOL_SIZE` added; every name the add-on sets is still read. The `@xterm/headless` dependencies are gone (the terminal engine is `libghostty-vt` as WebAssembly, no native binary). Daemon state moves to `${PASEO_HOME}/paseo.db` via Node's built-in `node:sqlite` (Node 24.24.0 in the image, SQLite 3.54.1, `isTransaction` present). The config schema drops the unused relay `endpoint`/`publicEndpoint` keys and adds `daemon.defaultSystemPrompt`; the add-on writes neither. `daemon.auth.password` and `worktrees.root` are unchanged.
- `@getpaseo/cli` 0.22.4 → 0.23.0: only additions (`paseo access ...`, `--account`, invites); every command the add-on runs is unchanged.
- Upgrade path, checked on the built image: data from the published 0.22.4-1 image (an agent with a completed Pi turn, the Home Assistant project) starts on 0.23.0 in ~15 s with the agent, its timeline and the project intact, and a new Pi turn against a local OpenAI-compatible mock completes. The published 0.22.4-1 image started on the migrated data does not list the agents any more, hence the CHANGELOG hint to restore the pre-update backup to go back.
- Release notes: three breaking entries. OpenAI TTS retirement → `warn-openai-tts-retired`. Custom speech endpoints no longer inherit saved-setting keys: the add-on saves none. `PASEO_TERMINAL_VT_ENGINE=xterm` removed: the add-on never set it; the quick start shows `Launched terminal worker` and the smoke suite's terminal checks pass. Changed: blank `PASEO_HOME` treated as unset (the add-on always sets `/data/home/.paseo`); the rest is app UI. Security entries: access control and device approval → `own-access-control`; per-account push scoping → CHANGELOG note; the others need no add-on change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4); the companion changes carry the spec deltas.

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.23.0-1`.
