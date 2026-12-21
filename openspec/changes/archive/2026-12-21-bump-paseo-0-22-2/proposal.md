## Why

Paseo 0.22.2 is out (stable, npm `latest`, tag `v0.22.2`). It adds a bundled Mistral Vibe provider (`vibe-acp`) with usage tracking, a plugin sidebar footer icon API, and `workflow_v2` Hub trigger support, and fixes many app and agent issues: the mode picker and **Rewind** menu missing on an idle or post-restart chat, pasting text with an image dropping the text, rewinding a message dropping its attachments, dictation dropping or duplicating segments, a stuck first Claude Code tool call after compaction, Codex hook rejections ending silently, **Import Session** finding no sessions for plugin providers right after startup, File Explorer trimming spaces from filenames, and a corrupt `projects.json` being overwritten. The add-on bundles Paseo 0.22.1, so users only get these once the pin moves.

## What Changes

- Pin Paseo 0.22.2 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.22.2-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.22.2** with its user-visible changes, the new Mistral Vibe provider, and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump itself does not change the add-on's specified behaviour (AGENTS.md Rule 1.4). Its companion change in the same PR, `add-mistral-vibe-provider`, adds the new bundled provider to the `providers` option and the providers hook (with an `agent-providers` spec delta). Checks:

- `paseo-anchors.sh --diff 0.22.1 0.22.2`: every count unchanged; only the exact `"/_expo/static/js/web/__common-<hash>.js"` string from `index.html` moved (new hash, same `"/_expo/` prefix the nginx `sub_filter` rewrites), so the script exits 1 ("ANCHORS CHANGED") for that hash alone. `index.html`'s root-absolute paths are identical apart from chunk hashes. `--check 0.22.2`: all ingress anchors present.
- `check-providers.sh 0.22.2`: built-in `claude codex copilot omp opencode pi`, plugin `antigravity fx goose hermes hoplite mistral-vibe muse`, hoplite excluded. It fails on the pin alone (`mistral-vibe` missing from the option) and passes with the companion change.
- `npm pack` diff of `@getpaseo/server` 0.22.1 → 0.22.2: new `builtin-plugins/mistral-vibe-provider`; `former-acp-providers.js` adds `mistral-vibe` (`vibe-acp`) to the legacy `extends: "acp"` migration (the add-on never writes such an entry); executable resolution gains plugin fallback directories (used only when the provider's runtime settings do not set `PATH`; the add-on puts every CLI on the daemon PATH); agent manager, ACP, Claude, Codex, OMP and Pi provider fixes. The set of `PASEO_*` names the server reads is identical.
- `dist/server/server/web-ui.js`: static asset content negotiation now uses Express' `acceptsEncodings` (Brotli preferred, `Vary: Accept-Encoding` on every non-HTML asset, 406 only when a client refuses every encoding including identity). Under ingress nginx sends no `Accept-Encoding` to the daemon (`proxy_set_header Accept-Encoding ""` in `nginx/paseo.conf.tpl`), so the daemon still answers uncompressed and `sub_filter` keeps working; `index.html` is never compressed. The ingress suite proves it.
- `@getpaseo/cli` 0.22.1 → 0.22.2: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4). Specified behaviour changes are in the companion change `add-mistral-vibe-provider`.

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.22.2-1`.
