## Why

Paseo 0.23.2 is out (stable, npm `latest`, tag `v0.23.2`), together with 0.23.1 the day before. 0.23.1 stops listing, paging and searching archived agents from reading every stored record (which paused the daemon on hosts with thousands of archived agents), fixes the **Updating messages** banner staying stuck for 65 seconds after opening a cached chat that is more than one page behind, keeps separate Codex user seats in the same ChatGPT Team/Business/Enterprise workspace as separate usage cards (Codex usage card visibility and order preferences reset once), and normalises `null` optional fields in edited workspace records. 0.23.2 declares `@noble/curves` directly in `@getpaseo/server` so a clean `pnpm` install starts. The add-on bundles Paseo 0.23.0, so users only get these once the pin moves. Pi 1.12.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.23.2 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.23.2-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.23.2** with its user-visible changes and the Pi release current at release time (**1.12.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.23.0 0.23.2`: every anchor count is unchanged; the only moved line is the exact `"/_expo/static/js/web/__common-<hash>.js"` string from `index.html` (new chunk hash). It keeps the root-absolute `"/_expo/` prefix that nginx's `sub_filter` rule rewrites, so the ingress adapter is unaffected. `--check 0.23.2`: all ingress anchors present.
- `check-providers.sh 0.23.2`: the providers option matches (hoplite excluded). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.23.0 → 0.23.2: `dist/server/server/web-ui.js` is byte-identical, `index.html` only changes chunk hashes, and the set of `PASEO_*` names the server reads is identical. Server changes are in agent storage and listing (archived-agent paging, new partial expression indexes in `paseo.db` that add no columns and that older daemons keep in sync, a `unicode_lower` SQLite function for Windows paths), the workspace registry, agent subscriptions and background work, the session, and the Codex usage source plugin (per-account keys). The only new dependency is `@noble/curves` (already used, now declared). None of these read anything the add-on sets; the add-on installs Paseo with npm, not pnpm.
- `@getpaseo/cli` 0.23.0 → 0.23.2: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config`, `paseo access ...` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.23.2-1`.
