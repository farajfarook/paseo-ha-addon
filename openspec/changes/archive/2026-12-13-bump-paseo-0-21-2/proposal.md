## Why

Paseo 0.21.2 is out (stable, npm `latest`, tag `v0.21.2`). It is a patch release: an **Archived** tab in the Command Center for archived workspaces and agents, link destinations on hover and an outline rail for long chats on desktop and web, the usage summary on the mobile sidebar, a security section (dependency updates, exact dependency pins, OpenCode settings no longer logged, stricter env validation, the unused `/public` route removed) and many fixes (Enter in narrow windows, agent records after a crash, Codex sleep steps, Pi `speak` tool in voice mode, several Android crashes). The add-on bundles Paseo 0.21.1, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.107.0 are already the latest releases. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.21.2 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.21.2-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.21.2** with its user-visible highlights, the blank-password change and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump itself does not change the add-on's specified behaviour (AGENTS.md Rule 1.4). Two companion changes in the same PR carry what the release needs:

- `drop-public-route-anchor` (tooling, `skip_specs`): `paseo-anchors.sh --check 0.21.2` failed because upstream removed the unused `/public` static route, which one anchor counted. The adapter does not use that route.
- `treat-blank-password-as-unset` (`ingress-web-ui` delta): 0.21.2 refuses to start with a whitespace-only `PASEO_PASSWORD`, which the add-on passed through from its `password` option; the add-on now treats such an option as no password.

Checks:

- `paseo-anchors.sh --diff 0.21.1 0.21.2`: one count moved, `server: app.use("/public")` 1→0 (see `drop-public-route-anchor`); in the exact-string list only the `__common-<hash>.js` chunk in `index.html` got a new content hash, which keeps the `"/_expo/static/js/web/` prefix that nginx's `"/_expo/` `sub_filter` rewrites. With the companion change `--check 0.21.2` passes. The ingress browser suite is run.
- `check-providers.sh 0.21.2`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is unchanged.
- `npm pack` diff of `@getpaseo/server` 0.21.1 → 0.21.2: `dist/server/server/web-ui.js` is byte-identical; `web-ui/index.html` differs only in chunk hashes. The `PASEO_*` names the server package reads are identical. `config.js` now rejects an unrecognized `PASEO_RELAY_USE_TLS`/`PASEO_RELAY_PUBLIC_USE_TLS` value (the add-on sets neither) and a whitespace-only `PASEO_PASSWORD` (handled by `treat-blank-password-as-unset`). `bootstrap.js` drops the `/public` route and uses a dedicated JSON parser for the loopback-only `/api/terminal-activity` route. The rest is agent providers, agent messages, timeline and atomic file writes.
- `@getpaseo/cli` 0.21.1 → 0.21.2: the command and option surface is identical, so `paseo daemon run/stop/restart/status/config/set-password`, `paseo project` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed or `### Notes` entries. The `### Security` entries were checked against the add-on: the env validation and the `/public` route are covered by the companion changes; dependency updates, exact pins, the OpenCode log change and the fork checks need nothing from the add-on.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.2-1`.
