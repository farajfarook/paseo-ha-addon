# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.22.0 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; add-on version 0.22.0-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.22.0; every moved --diff count reviewed against shim.js/nginx (code-split chunks load through the mock ingress with the prefix)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; quick start (health, terminal worker, local IPC socket, CLI without PASEO_PASSWORD with password + direct port); smoke, direct-port and providers suites pass
- [x] 2.3 agent-config and ingress suites pass
