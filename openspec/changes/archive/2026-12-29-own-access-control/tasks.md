# Tasks

## 1. Implementation
- [x] 1.1 `init-paseo.sh`: when `paseo.db` exists and `paseo access status --json` reports a mode other than `open`, run `paseo access disable` (offline, `PASEO_PASSWORD` dropped) and log a warning without secrets; a status that cannot be read is logged as a warning and startup continues
- [x] 1.2 DOCS.md: access control paragraph under "Remote access" and a troubleshooting log-line row
- [x] 1.3 CHANGELOG entry line for the user-visible behaviour

## 2. Verification
- [x] 2.1 Direct-port case E: ingress `/api/status` 401 after `paseo access enable`; after a restart the warning, `mode: open` and ingress 200; agent-config: no "Could not read" warning on any start
- [x] 2.2 shellcheck, docs test; smoke, direct-port, providers, agent-config and ingress suites pass on the final image
