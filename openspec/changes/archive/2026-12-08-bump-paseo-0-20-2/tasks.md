# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.20.2 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; add-on version 0.20.2-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.20.2; every moved --diff count reviewed against shim.js/nginx (new Metro runtime, common and lazy chunks under "/_expo/, KaTeX fonts under "/assets/)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; smoke, direct-port and providers suites pass
- [x] 2.3 agent-config suite passes
- [x] 2.4 ingress suite passes; all lazy chunks load through the mock ingress with the prefix
