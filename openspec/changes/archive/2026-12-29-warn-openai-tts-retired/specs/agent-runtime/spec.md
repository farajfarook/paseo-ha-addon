# Spec Delta

## MODIFIED Requirements

### Requirement: Voice and dictation options
The add-on SHALL expose options to enable dictation and voice mode and to choose the speech provider (`local` or `openai`). Both features SHALL be disabled by default. When voice mode uses the `openai` speech provider and no OpenAI-compatible text-to-speech server is configured (OpenAI retired its hosted text-to-speech; Paseo 0.23 and later need such a server for voice mode), the add-on SHALL log a warning that explains how to configure one.

#### Scenario: Default install has no speech models
- **WHEN** the add-on starts with default options
- **THEN** dictation and voice mode are unavailable in the Paseo UI and no local speech models are downloaded

#### Scenario: Enable local dictation
- **WHEN** the user enables dictation with the `local` speech provider and restarts
- **THEN** the dictation control is available in the Paseo UI and the required local models are downloaded into persistent storage once

#### Scenario: OpenAI speech
- **WHEN** the user enables dictation or voice mode with the `openai` speech provider, supplies `OPENAI_API_KEY` via the environment options and, for voice mode, an OpenAI-compatible speech server (`OPENAI_TTS_BASE_URL` in the environment options or a server saved in Paseo's voice settings)
- **THEN** dictation and voice mode use OpenAI and that server for speech, no local speech models are downloaded, and the add-on logs no speech warning

#### Scenario: OpenAI voice mode without a speech server
- **WHEN** the user enables voice mode with the `openai` speech provider but configures no OpenAI-compatible speech server, or only `api.openai.com`
- **THEN** the daemon still starts, dictation keeps working, and the add-on log explains that voice mode is unavailable and which environment variables to add

#### Scenario: Unusable speech server saved in Paseo's voice settings
- **WHEN** the user enables voice mode with the `openai` speech provider and Paseo's voice settings hold a server URL that is `api.openai.com` or not an http(s) URL
- **THEN** the add-on log explains that voice mode is unavailable because of the saved server, which is used instead of the environment options, and that it must be replaced or cleared there

#### Scenario: Local speech unsupported on platform
- **WHEN** the user enables local speech on a platform where the local speech engine cannot load
- **THEN** the daemon still starts, the Paseo UI remains usable, and the add-on log explains that local speech is unavailable
