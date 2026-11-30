## Why

Paseo 0.18.2 is out (stable, npm `latest`, tag `v0.18.2`). It redesigns the model picker (cross-provider search, per-provider model lists in settings), adds a Files tree filter and file actions on chat file links, live Claude and Codex usage updates, a much faster `paseo` CLI start, native question cards for plugin ACP providers such as Antigravity, OMP background jobs, and plugin HTTP tunnels (built-in `cloudflared` and Tailscale Funnel tunnel providers). It fixes, among others, phone photos and large image batches failing to send, long chats crashing with React error #185, steering messages splitting replies, Pi history opening empty, a rejected Pi extension prompt crashing the daemon worker, idle Claude agents marked failed after a clean exit and OMP turns timing out while streaming. The add-on bundles Paseo 0.18.1, so users only get these once the pin moves.

Pi 1.7.0 is the latest stable Pi (installed on start when selected, not bundled); `ha` 6.0.0 and `gh` 2.106.0 are already current.

## What Changes

- Pin Paseo 0.18.2 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.18.2-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.18.2** with its user-visible highlights, a note that the image ships neither `cloudflared` nor `tailscale` (so the new tunnel providers report "not installed"), and the Pi release current at release time (**1.7.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --check 0.18.2`: all ingress anchors present.
- `paseo-anchors.sh --diff 0.18.1 0.18.2`: one count moved, `bundle: "/_expo/ string literals` 2 → 3. Reviewed against the entry bundles: 0.18.2 splits the daemon client's relay E2EE transport into a new lazy chunk, `/_expo/static/js/web/daemon-client-relay-e2ee-transport-<hash>.js`, referenced from a Metro `paths` map on its own line (module 3718), the same shape as the existing lazy chunks (attachment stores, ZXing barcode detector) since 0.13.0. The path is a root-absolute `"/_expo/` string literal, which nginx's `sub_filter '"/_expo/' '"$http_x_ingress_path/_expo/'` already prefixes in JavaScript responses, and the chunk itself contains no root-absolute `/_expo`, `/api`, `/public` or `/ws` literals. The hint shape (`__PASEO_INITIAL_DAEMON_CONNECTION__`, `useTls`, injection before `</head>`) is unchanged. Compatible; the ingress browser suite runs on the built image to prove it.
- `check-providers.sh 0.18.2`: built-in `claude codex copilot omp opencode pi`, plugin `antigravity fx goose hermes hoplite muse`, hoplite excluded; the providers option matches. The two new built-in plugins, `cloudflared-tunnel` and `tailscale-funnel`, are tunnel providers, not agent providers. They only run when a plugin asks for a tunnel and spawn `cloudflared` / `tailscale` from `PATH`; neither is in the image, so they report "not installed" and nothing is exposed.
- `npm pack` diff of `@getpaseo/server` 0.18.1 → 0.18.2: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` changes only the entry bundle hash. The set of `PASEO_*` names the server reads is identical. Server changes outside the agent providers and usage sources: plugin runtime (tunnels, compiler), file upload (chunked images), terminal palette, workspace lookup, pid-lock parsing without zod (same fields), a new zero-zod `daemon-files.js` for the thin CLI, and a loopback agent endpoint that reuses the primary listener when it is loopback-reachable (otherwise binds `127.0.0.1:0`). No HTTP route, port or `/ws` handling that the add-on relies on changes.
- `@getpaseo/cli`: rebuilt into lazily loaded chunks (faster startup); the `bin/paseo` entry is unchanged. The `paseo daemon run/stop/restart/status/config` and `paseo provider ls` commands the add-on uses are exercised by the smoke, direct-port, providers and agent-config suites.
- Release notes: no breaking, removed or `### Notes` entries; two `Changed` entries (unattended Hub runs auto-deny unexpected permission prompts, compact delegated turn-end notices) that do not touch the add-on.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.18.2-1`.
