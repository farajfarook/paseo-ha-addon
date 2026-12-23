## Why

Paseo 0.22.4 is out (stable, npm `latest`, tag `v0.22.4`). It adds an opt-in **Hide notification previews** toggle (Settings → Notifications) so push notifications omit message text, commands, paths and plugin details; gives gateway-prefixed Claude model IDs (such as `gateway/claude-opus-5-5[1m]`) the `xhigh` effort level when the underlying model supports it; removes audible pauses between TTS sentences in voice mode and stops the voice thinking tone looping after voice mode stops; keeps leading/trailing spaces in **Copy path** in Files; and fixes several layout issues (wide dialogs, sidebar rows at larger interface sizes, inline code next to CJK punctuation, dragging a tab over an HTML preview). The add-on bundles Paseo 0.22.3, so users only get these once the pin moves. Pi 1.11.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.22.4 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.22.4-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.22.4** with its user-visible changes and the Pi release current at release time (**1.11.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.22.3 0.22.4`: every anchor count is unchanged; the only moved line is the exact `"/_expo/static/js/web/__common-<hash>.js"` string from `index.html` (new chunk hash). It keeps the root-absolute `"/_expo/` prefix that nginx's `sub_filter` rule rewrites, so the ingress adapter is unaffected. `--check 0.22.4`: all ingress anchors present.
- `check-providers.sh 0.22.4`: the providers option matches (hoplite excluded). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.22.3 → 0.22.4: `dist/server/server/web-ui.js` is byte-identical, `index.html` only changes the `__common` and entry bundle hashes, and the set of `PASEO_*` names the server reads is identical. Server changes are in push notifications (new payload redaction behind a per-device preference), the Claude provider (gateway model effort levels; the `--version` probe now runs behind the session's launch wrap), OpenCode v2 turns/usage, TTS, git helpers (shared `-c` config args, `paseo.json` watch retry when the file appears later), worktrees and workspace scripts, forge services, the Muse and Copilot plugin usage/connection code, and a new terminal-attention module. None of these read anything the add-on sets.
- `@getpaseo/cli` 0.22.3 → 0.22.4: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, `### Notes` or `### Security` entries. The one `Changed` entry moves Paseo's own Docker image from Debian 12 to Debian 13; the add-on does not use that image (it builds on the Home Assistant Alpine base images in `paseo/build.yaml`), so it does not apply.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.22.4-1`.
