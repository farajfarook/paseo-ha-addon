## Why

Paseo 0.23.0 adds **access control** (experimental "multiplayer hosts"): Settings → Access in the app, or `paseo access enable`. With it on, every connection except the local CLI needs an invite (or the daemon password); the setting is stored in Paseo's database (`paseo.db`) and survives restarts.

In the add-on that breaks the `ingress-web-ui` requirement "Home Assistant authentication on ingress": nginx reaches the daemon without an invite, and with the daemon password only when the add-on's `password` option is in use. Checked on the 0.23.0 image: after `paseo access enable`, `/api/status` from a non-loopback client behind the trusted proxy (what the ingress path looks like to the daemon) answers 401, and a `paseo` client over TCP gets "Authentication required: This host requires an invite". Any phone or browser that was never invited, or a browser whose storage was cleared, is then locked out of the sidebar, and the only way to create an invite or turn it off again is the CLI inside the container, which users of the add-on cannot reach. It is the same situation as the daemon password set in the app (Paseo 0.20, change `own-daemon-password`).

## What Changes

- `init-paseo.sh`: on every start, before the daemon runs and only when `${PASEO_HOME}/paseo.db` exists, read `paseo access status --json` (offline: Paseo edits the database directly when no daemon runs). If the status cannot be read (the command fails or prints no `mode`), log a warning with the CLI's error message (`.error.message` of its JSON error on stderr, else the last stderr line; both lookups are non-fatal under bashio's `errexit`) and continue. When `mode` is not `open`, run `paseo access disable` and log a warning that Home Assistant controls who opens the sidebar and points to the add-on's `password` option for direct access. Both calls drop `PASEO_PASSWORD`, like the password block above them. Without the database nothing can have turned access control on (it is created by the first 0.23 daemon start), so a first start or an upgrade from 0.22 does not touch it.
- Paseo's separate invite requirement for **relay** connections (`relayRequiresAuth`, one-way in Paseo) is left as Paseo set it: relay connections never carry the sidebar, and an invite there is Paseo's own pairing security.
- DOCS.md: access control is turned off on start, with a log-line entry in the troubleshooting table.
- Direct-port test: new case E turns access control on live with `paseo access enable`, checks that the ingress then gets 401 on `/api/status` (the lockout), restarts the add-on, and checks the warning, `mode: open`, and 200 through the ingress. Agent-config checks that no start logs "Could not read Paseo's access control" (every start after the first has the database).

Decision (unattended release run): Home Assistant already authenticates every sidebar user, and the add-on specifies that the sidebar never asks for Paseo credentials and that a restart always gets the user back in. So the add-on owns access control, as it owns the daemon password. A user who wants to protect direct access sets the add-on's `password` option. Access control turned on in the app works until the next add-on restart.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ingress-web-ui`: MODIFIED requirement "Home Assistant authentication on ingress": access control turned on in Paseo is turned off on every start, with a scenario for it.

## Impact

- `paseo/rootfs/etc/s6-overlay/scripts/init-paseo.sh` (shipped; released with the version bump of `bump-paseo-0-23-0` in the same PR).
- `paseo/DOCS.md`, `paseo/CHANGELOG.md`.
- `paseo/tests/direct-port/run.sh`, `paseo/tests/agent-config/run.sh` (test only).
- `openspec/specs/ingress-web-ui/spec.md` (modified requirement, applied on archive).
