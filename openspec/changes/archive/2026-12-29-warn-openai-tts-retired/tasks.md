# Tasks

## 1. Implementation
- [x] 1.1 `init-paseo.sh`: warn when `voice_mode` uses `speech_provider: openai` without a usable OpenAI-compatible TTS server (saved voice settings, `OPENAI_TTS_BASE_URL`, `OPENAI_BASE_URL`; judged like Paseo; a separate message when an unusable saved URL wins)
- [x] 1.2 DOCS.md (option row, Voice and dictation, troubleshooting row), `translations/en.yaml` option description, README FAQ
- [x] 1.3 CHANGELOG line telling users what to add

## 2. Verification
- [x] 2.1 Agent-config cases: warning without a server and with `api.openai.com`; no warning with a LAN `OPENAI_TTS_BASE_URL`, a server saved in the voice settings, or dictation only; saved `api.openai.com` winning over env_vars gets the voice-settings warning
- [x] 2.2 YAML parse, shellcheck, docs test; all image suites pass on the final image
