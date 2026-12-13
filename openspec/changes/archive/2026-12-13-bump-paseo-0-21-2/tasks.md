# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.21.2 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; add-on version 0.21.2-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.21.2; --diff reviewed: the `/public` route count (drop-public-route-anchor) and the moved `__common-<hash>.js` string checked against shim.js/nginx (step 2)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; quick start; smoke, direct-port and providers suites pass
- [x] 2.3 agent-config and ingress suites pass
