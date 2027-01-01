## Why

Paseo 0.23.3 is out (stable, npm `latest`, tag `v0.23.3`). It organises Settings per saved host, adds live search to **Settings → Shortcuts**, moves plugin management to one global **Plugins** entry, and fixes a long list of bugs: a timed-out turn start no longer runs the same prompt twice, queued follow-ups after `/compact` or another slash command run in their own turn, a queued prompt with an unsupported session mode no longer blocks later messages on mode-less providers such as Pi, prompts sent to an unloaded chat right after a daemon restart are no longer lost, **Rewind** resumes idle chats again, full browser storage no longer stops new chats on the web client, and an unrelated `pkill -f` can no longer kill Paseo's shared process launcher (and with it every running agent). `paseo permit allow` now needs a request id or `--all`. The add-on bundles Paseo 0.23.2, so users only get these once the pin moves. Pi 1.12.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.23.3 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.23.3-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.23.3** with its user-visible changes, the `paseo permit allow` change, and the Pi release current at release time (**1.12.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.23.2 0.23.3`: every anchor count is unchanged; the only moved line is the exact `"/_expo/static/js/web/__common-<hash>.js"` string from `index.html` (new chunk hash). It keeps the root-absolute `"/_expo/` prefix that nginx's `sub_filter` rule rewrites, so the ingress adapter is unaffected. `--check 0.23.3`: all ingress anchors present.
- `check-providers.sh 0.23.3`: the providers option matches (hoplite excluded). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.23.2 → 0.23.3: `dist/server/server/web-ui.js` is byte-identical, `index.html` only changes chunk hashes, and the set of `PASEO_*` names the server reads is identical. The `paseo.db` schema is unchanged (no new tables, columns or indexes); agent writes now update only the changed columns and session mappings. Other server changes are in agent messaging and queues, the ACP/Codex/Copilot/Claude/OMP/Pi providers (custom ACP launches now honour the provider's configured command and `env.PATH`), plugin sessions, the file explorer, git diff budgets, the `worktree-include` plugin (EPIPE fix) and the process launcher, whose helper now runs from a `process-launcher-worker.cjs` file in its private socket directory instead of `node -e <source>`. The add-on's s6 run script only kills processes matching `Paseo Supervisor`/`Paseo Daemon` or the server's supervisor/daemon-worker paths, so it neither matched the old helper nor matches the new one.
- `@getpaseo/cli` 0.23.2 → 0.23.3: the set of commands, arguments and options is identical, so `paseo daemon run/stop/restart/status/config`, `paseo access ...` and `paseo provider ls` are unchanged. The add-on does not use `paseo permit`.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.23.3-1`.
