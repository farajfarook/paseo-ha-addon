# Tasks

## 1. Add-on
- [x] 1.1 `init-paseo.sh`: remove a daemon password stored in Paseo's `config.json` on every start (`config get --json`, `set-password --remove`, both without `PASEO_PASSWORD`) and log a warning without the password or hash
- [x] 1.2 DOCS.md: the add-on's `password` option is the only daemon password; one set in the Paseo app is removed on the next start
- [x] 1.3 CHANGELOG: name the removal in the 0.20.2-1 entry

## 2. Spec
- [x] 2.1 `ingress-web-ui` delta: MODIFIED requirement "Home Assistant authentication on ingress" with a scenario for a password set in the app

## 3. Tests
- [x] 3.1 `paseo/tests/direct-port/run.sh` case C: stored password removed, warning logged, hash not logged and gone from `config.json`, ingress `/api/status` -> 200
- [x] 3.2 Negative check: case C fails on the built image with the old `init-paseo.sh`
- [x] 3.3 Direct-port, smoke and agent-config suites pass on the built image
