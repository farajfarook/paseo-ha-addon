## Why

Paseo 0.21.3 is out (stable, npm `latest`, tag `v0.21.3`). It is a bug-fix release: finished turns no longer stay expanded while you scroll, Command Center results and highlight no longer jump while you type, the Agent finished alert waits for a lead agent's subagents, New workspace no longer creates a second workspace when reopened during creation, voice mode no longer cuts off spoken replies longer than 60 seconds on Claude Code and Pi, Codex large generated images no longer fail turns and history, and hidden ACP prompts (e.g. Grok background task reminders) no longer show as user messages. Dictation now lets the speech provider detect the spoken language when no dictation language is set (it was English). The add-on bundles Paseo 0.21.2, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.107.0 are already the latest releases. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.21.3 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.21.3-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.21.3** with its user-visible highlights (including the dictation language change) and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.21.2 0.21.3`: every anchor count is unchanged; the only moved line is the exact root-absolute string list, where the `__common-<hash>.js` chunk in `index.html` got a new content hash. It keeps the `"/_expo/static/js/web/` prefix that nginx's `"/_expo/` `sub_filter` rewrites, so the ingress adapter is unaffected. `--check 0.21.3`: all ingress anchors present.
- `check-providers.sh 0.21.3`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.21.2 → 0.21.3: `dist/server/server/web-ui.js` is byte-identical and the `PASEO_*` names the server reads are identical. Server changes are in the agent manager and storage, the agent MCP tools, ACP and Codex providers, the provider catalog session, the archive listing (moved to `server/archive/`), dictation and speech. `@getpaseo/cli` 0.21.2 → 0.21.3: the command and option surface is identical, so `paseo daemon run/stop/restart/status/config/set-password`, `paseo project` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, `### Notes` or `### Security` entries. The one `Changed` entry (dictation language detection) touches speech: the add-on sets `PASEO_DICTATION_ENABLED`, `PASEO_VOICE_MODE_ENABLED` and the speech providers, but never a dictation language, so with 0.21.3 dictation detects the language for both `local` (Whisper/Parakeet/SenseVoice with an empty language) and `openai` (no `language` field sent). Users who want a fixed language can set `PASEO_DICTATION_LANGUAGE` in `env_vars`; the CHANGELOG says so.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.3-1`.
