# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.19.0 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; pin `ha` 6.1.0; add-on version 0.19.0-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.19.0; --diff moved `manifest.json: "/pwa-icon-*.png"` 2→4, reviewed against shim.js/nginx (new maskable icons, adapter fixed in `fix-ingress-maskable-icons`)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; smoke, direct-port and providers suites pass
- [x] 2.3 agent-config suite passes
- [x] 2.4 ingress browser suite passes
- [x] 2.5 ha-cli-check passes on `ha` 6.1.0
