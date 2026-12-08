# Tasks

## 1. Fix
- [x] 1.1 check-providers.sh: take each plugin provider's id from the registration that declares `command:` (last `id:` before the first `command: [`); fail loudly when a `provider.ts` has none

## 2. Verification
- [x] 2.1 bash -n and shellcheck -S warning pass
- [x] 2.2 Passes for 0.19.3 and 0.20.2; built-in and plugin provider lists identical to the old script for 0.13.0, 0.16.0, 0.17.1, 0.17.4, 0.18.2 and 0.19.3
- [x] 2.3 Broken inputs still fail (copies of the 0.20.2 package): Antigravity's `command:` line removed (loud error), a new provider plugin added, a provider missing from the option, Hoplite without `requiresConfiguration`
