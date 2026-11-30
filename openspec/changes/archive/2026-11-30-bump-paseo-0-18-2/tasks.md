# Tasks

## 1. Bump
- [x] 1.1 Pin Paseo 0.18.2 in paseo/build.yaml and both ARG lines of paseo/Dockerfile; add-on version 0.18.2-1; CHANGELOG entry
- [x] 1.2 paseo-anchors.sh --check and check-providers.sh pass for 0.18.2; --diff moved `bundle: "/_expo/` 2→3, reviewed against shim.js/nginx (new lazy relay-transport chunk path, covered by the `"/_expo/` sub_filter)

## 2. Verification
- [x] 2.1 docs test, shellcheck, YAML parse
- [x] 2.2 docker build; smoke, direct-port and providers suites pass
- [x] 2.3 agent-config suite passes
- [x] 2.4 ingress browser suite passes (bundle anchor moved for a new chunk path)
