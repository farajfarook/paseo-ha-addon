## Why

Paseo 0.23.0 (breaking): OpenAI discontinues its hosted text-to-speech (`/v1/audio/speech` on `api.openai.com`, 6 Jan 2027), so Paseo retired the official OpenAI TTS models and moved official OpenAI speech-to-text to `gpt-transcribe`. Voice mode's **Speaking** now needs an **OpenAI-compatible** server URL. In the 0.23.0 server (`speech/providers/openai/config.js`) the TTS endpoint is usable only when its base URL (saved voice settings first, then `OPENAI_TTS_BASE_URL`, then `OPENAI_BASE_URL`) is an http(s) URL whose host is not `api.openai.com`; otherwise `speech-runtime.js` reports realtime voice as unavailable ("OpenAI discontinued Text-to-Speech ..."). Dictation is unaffected.

The add-on's `speech_provider: openai` option sets the openai provider for dictation, voice STT and voice TTS, and its docs, the option description and the `agent-runtime` scenario "OpenAI speech" promise that voice mode works with `OPENAI_API_KEY` alone. On the add-on's Alpine images the local engine usually cannot load, so `openai` is the only speech option many users have. After the bump, voice mode with `openai` and only `OPENAI_API_KEY` silently stops working.

## What Changes

- `init-paseo.sh`: after the user's `env_vars` are exported, when `voice_mode` is on with `speech_provider: openai`, decide like Paseo whether a usable TTS server is configured: a server URL saved in the app's voice settings (`paseo daemon config get features.voiceMode.tts --json`, provider `openai`) wins, else `OPENAI_TTS_BASE_URL`, else `OPENAI_BASE_URL`; usable = an http(s) URL whose host is not `api.openai.com` (checked with Node's `URL` and `trim()`, the same parsing Paseo uses). If the URL that wins is not usable, log a warning that voice mode is unavailable and how to fix it: add `OPENAI_TTS_BASE_URL`/`OPENAI_TTS_API_KEY` or set the server in the voice settings, or, when an unusable URL saved in the voice settings is what wins, replace or clear that saved URL (adding an environment URL would not help). Options and environment are not changed: Paseo stays the one that decides.
- DOCS.md (option row, Voice and dictation, troubleshooting), the `speech_provider` option description in `translations/en.yaml`, and the README FAQ: voice mode with `openai` needs `OPENAI_TTS_BASE_URL` (and `OPENAI_TTS_API_KEY`, any value for a keyless server, so the OpenAI key is not sent to a third-party server: with an environment base URL Paseo falls back to `OPENAI_API_KEY`), and DOCS.md advises `https://` or a trusted network for such a server.
- Agent-config test: the warning is logged for `openai` voice mode without a server and with `OPENAI_BASE_URL` set to `api.openai.com` (blank-padded, upper case), and not with `OPENAI_TTS_BASE_URL` set to a LAN server, a server saved in the voice settings, or dictation only; a saved `api.openai.com` URL with a usable `OPENAI_TTS_BASE_URL` gets the warning that names the voice settings.

Decision (unattended release run): the add-on does not try to pick or run a TTS server for the user (there is no default compatible service it could choose) and does not turn voice mode off (Paseo already shows it as unavailable with its own message; dictation keeps working). It warns in the add-on log, where the existing local-speech warning already lives, and documents the fix.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `agent-runtime`: MODIFIED requirement "Voice and dictation options": the OpenAI scenario covers dictation with `OPENAI_API_KEY` and voice mode with an OpenAI-compatible speech server; new scenarios for voice mode without one and for an unusable server saved in the voice settings.

## Impact

- `paseo/rootfs/etc/s6-overlay/scripts/init-paseo.sh` (shipped; released with the version bump of `bump-paseo-0-23-0` in the same PR).
- `paseo/DOCS.md`, `paseo/translations/en.yaml`, `paseo/CHANGELOG.md`, `README.md`.
- `paseo/tests/agent-config/run.sh` (test only).
- `openspec/specs/agent-runtime/spec.md` (modified requirement, applied on archive).
