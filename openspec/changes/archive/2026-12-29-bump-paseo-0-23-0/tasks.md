# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.23.0 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; add-on version 0.23.0-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.23.0; --diff `bundle: "/_expo/` 16→17 reviewed against shim.js/nginx (every chunk loads prefixed through the mock ingress)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; quick start (health, terminal worker); upgrade from 0.22.4-1 data; smoke, direct-port and providers suites pass
- [x] 2.3 agent-config and ingress suites pass
