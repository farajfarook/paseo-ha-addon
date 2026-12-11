# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.21.1 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; pin gh 2.107.0; add-on version 0.21.1-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.21.1; --diff counts unchanged, the moved `__common-<hash>.js` string reviewed against shim.js/nginx (step 2)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; quick start; CLI-to-daemon check with a password and a non-loopback listen address; smoke, direct-port and providers suites pass
- [x] 2.3 agent-config and ingress suites pass
