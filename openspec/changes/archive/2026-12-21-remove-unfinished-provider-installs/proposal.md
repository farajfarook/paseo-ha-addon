## Why

A vendor-installed provider is only recorded in the stamp file (`/data/agents/.paseo-ha-providers.stamp`) once its install has finished. Deselection removes the providers listed in the stamp. So when the add-on stops while a vendor installer is still running (a restart, an update or a power cut during the first start after selecting it), the partly written directory under `/data/agents/bin/<provider>` has no stamp, and deselecting the provider later leaves it behind: up to ~630 MB for Mistral Vibe, ~2 GB for Hermes. Selecting the provider again would empty it first, but deselection did not honour the `agent-providers` requirement that deselecting a vendor-installed provider removes its whole directory. CodeRabbit raised it on PR #70 (the new Mistral Vibe provider exposed the existing gap again).

## What Changes

- `paseo/rootfs/etc/paseo-ha/init.d/20-providers.sh`: after the stamp-based removals, every script provider that is neither selected nor stamped and still has its directory gets that directory removed, with the log line `Removing the unfinished install of provider <id>`. Only the add-on's own per-provider directories (`PROVIDER_BIN_DIR`) are touched; nothing under `/data/home` is.
- `paseo/CHANGELOG.md`: one line in the 0.22.2-1 entry.
- `paseo/tests/providers/run.sh`: new case: unstamped `mistral-vibe` and `goose` directories are removed on a `[pi]` start, logged, `/data/home/.vibe` is kept, and the next start removes nothing.
- Spec delta for `agent-providers`: MODIFIED "Removing a vendor-installed provider" (unfinished installs too; new scenario).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `agent-providers`: MODIFIED requirement "Removing a vendor-installed provider".

## Impact

- `paseo/rootfs/etc/paseo-ha/init.d/20-providers.sh` (shipped with the 0.22.2-1 version bump in the same PR), `paseo/tests/providers/run.sh` (not shipped).
- Users with a leftover directory from an interrupted install of a provider they no longer select get it removed on the next start. Nothing changes for selected or completely installed providers.
