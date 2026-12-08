## Why

`check-providers.sh 0.20.2` fails: it lists a plugin provider `full-access` and misses `antigravity`, although Paseo 0.20.2 ships the same providers as 0.19.3. Paseo 0.20.0 moved Antigravity's auto-accept mode definition (`id: "full-access"`, `label: "Full access"`) into a constant at the top of `builtin-plugins/antigravity-provider/server/provider.ts`, above the provider registration. The script took the **first** `id:` line of each `*-provider` plugin's `provider.ts`, so it read the mode's id instead of the provider's. Its own comment says it should read the id of the registration.

`lint.yaml` runs the script for the pinned release, so the 0.20.2 bump cannot pass CI without this fix. Nothing changed for the add-on: with the fixed parser, 0.20.2's built-in providers are `claude codex copilot omp opencode pi` and its plugin providers `antigravity fx goose hermes hoplite muse`, as in 0.19.3.

## What Changes

- `.github/scripts/check-providers.sh` reads, per `*-provider` plugin, the last `id: "<id>",` line before the first `command: [` line, i.e. the id of the registration that declares the provider's CLI. Mode definitions before the registration (Antigravity since 0.20.0) or inside it after `command:` (Hermes' auto-accept mode) are ignored.
- A `provider.ts` without such an id now fails loudly with the file name instead of being skipped silently.

Tooling only: no shipped file changes, so this change needs no version bump of its own (it ships in the same PR as the 0.20.2 bump).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. No spec describes how the CI script parses the plugins; the add-on's behaviour does not change (`skip_specs`).

## Impact

- `.github/scripts/check-providers.sh` (CI `lint.yaml` "Documentation and pins" job, README "Bumping Paseo", release runs).
