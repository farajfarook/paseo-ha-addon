## Why

Paseo 0.19.0 is out (stable, npm `latest`, tag `v0.19.0`). It lets a chat switch to another provider and keep its conversation (chat history now stored on the host), keeps queued messages on the host so they survive reloads and restarts, puts agent tools behind one Enable tools setting, adds a connected devices list, asks once per host before running a plugin's code, cuts CPU use while agents run and steadies streaming replies. It fixes, among others, thinking level, mode and model changes snapping back, Send now cancelling the running turn, an image over 2000 px breaking later turns, Pi turns never finishing when an extension handles the prompt, and a failed Codex start crashing the daemon. The add-on bundles Paseo 0.18.2, so users only get these once the pin moves.

The Home Assistant CLI 6.1.0 is out as well (adds the interactive `ha repl` command; no other code change since 6.0.0). Pi 1.7.0 is the latest stable Pi (installed on start when selected, not bundled); `gh` 2.106.0 is already current.

## What Changes

- Pin Paseo 0.19.0 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; pin `ha` 6.1.0 in `paseo/build.yaml` and `ARG HA_CLI_VERSION`; add-on version `0.19.0-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.19.0** with its user-visible highlights, the relay end-to-end encryption requirement (apps older than 0.13.0 cannot connect through the relay), the maskable icon fix of the companion change, the `ha` 6.1.0 update, and the Pi release current at release time (**1.7.0**; installed on start when selected, not bundled in the image).

The bump itself does not change the add-on's specified behaviour (AGENTS.md Rule 1.4). The companion change `fix-ingress-maskable-icons` adapts the ingress adapter to the new manifest icons. Checks:

- `paseo-anchors.sh --check 0.19.0`: all ingress anchors present.
- `paseo-anchors.sh --diff 0.18.2 0.19.0`: one count moved, `manifest.json: "/pwa-icon-*.png"` 2 → 4. `web-ui/manifest.json` now lists `pwa-icon-192.png`/`pwa-icon-512.png` with `purpose: "any"` and two new icons, `/pwa-icon-maskable-192.png` and `/pwa-icon-maskable-512.png`, with `purpose: "maskable"`. nginx only rewrote the two old file names, so under ingress the new icons would point at Home Assistant's root instead of the add-on: a real adapter change, made in `fix-ingress-maskable-icons`. Nothing else in the hint (`__PASEO_INITIAL_DAEMON_CONNECTION__`, `useTls`, injection before `</head>`), `index.html` or the entry bundle's root-absolute literals moved.
- `check-providers.sh 0.19.0`: built-in `claude codex copilot omp opencode pi`, plugin `antigravity fx goose hermes hoplite muse`, hoplite excluded; the providers option matches. The built-in plugin directory list is unchanged.
- `npm pack` diff of `@getpaseo/server` 0.18.2 → 0.19.0: `dist/server/server/web-ui.js` is byte-identical (pre-compressed `.br`/`.gz` files were already served in 0.18.2; nginx sends `Accept-Encoding: ""`, so the daemon keeps sending plain bodies that `sub_filter` can rewrite). The `PASEO_*` names the server reads only gain `PASEO_AGENT_UPDATE_PERF_E2E`, `PASEO_BROWSER_DEFAULT_PARTITION` and `PASEO_BROWSER_NAMED_PROFILE_PREFIX`; none the add-on sets is gone. The persisted config schema still has `worktrees.root` and `agents.providers`, the two keys the add-on writes with `paseo daemon config`.
- `@getpaseo/cli` 0.19.0 is rebuilt into new lazy chunks and now declares `engines.node >= 22.16.0`; the image's Alpine `nodejs` is 24.x, so the first breaking note is met. The `paseo daemon run/stop/restart/status/config` and `paseo provider ls` commands the add-on uses are exercised by the smoke, direct-port, providers and agent-config suites.
- Release notes, breaking: Node.js ≥ 22.16.0 (met, above); relay connections require protected end-to-end encryption by default, so apps older than 0.13.0 cannot connect through the relay (the add-on only passes the `relay` on/off switch through; CHANGELOG tells users). Security: loopback origin matching is restricted to `localhost`, `127.0.0.1` and `::1`; nginx already sends `Origin: http://127.0.0.1:6767` and `Host: 127.0.0.1:6767` to the daemon, proven by the direct-port and ingress suites. Client file access to the daemon's own state under the Paseo home is blocked; the add-on keeps that home at `/data/home/.paseo`, outside the folders agents work in. `Changed` entries (archive keeps dirty worktrees, Import session, draft-close prompt, Cmd/Ctrl+click, `send_agent_prompt` notices) do not touch the add-on. No `### Notes` section.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.19.0-1`.
