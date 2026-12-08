## Why

Paseo 0.20.0 adds **live daemon passwords**: a password can be set, changed or removed from Settings → Devices in the app (and with `paseo daemon set-password`) without a restart. Paseo stores it in its own `config.json` under `daemon.auth.password`, and it applies to every connection.

In the add-on that breaks the `ingress-web-ui` requirement "Home Assistant authentication on ingress": nginx authenticates to the daemon only with the add-on's own `password` option (and only when the direct port is enabled), so with a password set in the app the sidebar asks for it. Checked on the 0.20.2 image behind the mock ingress: with a stored password `/api/status` through the ingress answers 401 instead of 200. If the user forgets that password they have no way back in short of reinstalling, because the only terminal is inside the locked UI. The CLI command already existed before 0.20 (with a restart); the app button makes it one click away.

## What Changes

- `init-paseo.sh`: on every start, before the daemon runs, read `daemon.auth.password` with `paseo daemon config get --json` (which redacts the value). If one is stored, remove it with `paseo daemon set-password --remove` (offline, it only edits `config.json` and keeps every other key) and log a warning that points to the add-on's `password` option. Both calls drop `PASEO_PASSWORD` so they see the stored value. Neither the password nor its hash is logged. `paseo daemon config unset` cannot be used: Paseo refuses it for this path.
- The add-on's `password` option keeps working as before: with port 6767 mapped it is passed as `PASEO_PASSWORD`, which Paseo treats as managed by the environment (the app refuses to change it).
- DOCS.md: the daemon password is the add-on's `password` option; a password set in the Paseo app is removed on the next start.
- Direct-port test: new case C seeds `config.json` with a stored password hash and checks the warning, that the hash is not logged and is gone from `config.json`, and that a password-protected route (`/api/status`) answers 200 through the ingress.

Decision (unattended release run): keeping the sidebar password-free and recoverable by a restart is what the add-on specifies, so the add-on owns the daemon password. A user who wants a password for direct access sets the `password` option. A password set in the app still works until the next add-on restart.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ingress-web-ui`: MODIFIED requirement "Home Assistant authentication on ingress": the add-on's `password` option is the only daemon password; a password stored by Paseo itself is removed on start, with a scenario for a password set in the app.

## Impact

- `paseo/rootfs/etc/s6-overlay/scripts/init-paseo.sh` (shipped; released with the version bump of `bump-paseo-0-20-2` in the same PR).
- `paseo/DOCS.md`, `paseo/CHANGELOG.md`.
- `paseo/tests/direct-port/run.sh` (test only).
- `openspec/specs/ingress-web-ui/spec.md` (modified requirement, applied on archive).
