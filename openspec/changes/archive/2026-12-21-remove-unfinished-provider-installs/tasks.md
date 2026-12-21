# Tasks

## 1. Hook
- [x] 1.1 `20-providers.sh`: remove the directory of every deselected, unstamped script provider, with a log line

## 2. Tests
- [x] 2.1 `paseo/tests/providers/run.sh`: unfinished `mistral-vibe` and `goose` installs removed on a `[pi]` start, logged, `/data/home/.vibe` kept, nothing removed on the next start
- [x] 2.2 Negative check: the new case fails with the hook before this change
- [x] 2.3 shellcheck and `bash -n`; image rebuilt; smoke, direct-port, providers, agent-config and ingress suites pass
