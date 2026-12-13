## Why

Paseo 0.21.2 stops the daemon from starting when `PASEO_PASSWORD` contains only whitespace (upstream #13069, under `### Security`). The add-on passes its `password` option to the daemon as `PASEO_PASSWORD` whenever the option is non-empty and port 6767 is mapped. With a password of only spaces the add-on therefore crash-loops on 0.21.2: checked on the built 0.21.2 image with `"password": "   "` and the direct port, the daemon logs `PASEO_PASSWORD contains only whitespace` and s6 restarts it until it gives up; `/api/health` never answers, so the sidebar is down too.

Before 0.21.2 the same option was worse: Paseo trimmed the value to an empty string and ran without a password, while the add-on had already switched the daemon to `0.0.0.0` because it saw a non-empty option. Checked on the published 0.20.3-1 and 0.21.1-1 images: `/api/status` on port 6767 answered 200 from another host with no bearer. That breaks the `ingress-web-ui` requirement that direct access always needs a password.

## What Changes

- `init-paseo.sh`: a `password` option made only of whitespace is treated as empty, with a warning in the add-on log ("The password option contains only whitespace; it is treated as empty"). Whitespace is decided with JavaScript's `trim()` (the value passed to `node` through the environment, not the command line), the same definition Paseo uses, so characters such as U+00A0 and U+FEFF count as blank too; bash's `[[:space:]]` does not cover them in every locale (CodeRabbit, PR #62). The rest of the direct-port logic is unchanged, so with port 6767 mapped the add-on logs the existing "mapped but no password" warning and keeps the daemon loopback-only. `PASEO_PASSWORD` is not set, so the daemon starts.
- DOCS.md (Remote access): a password of only spaces counts as no password.
- Direct-port test: new case D starts the add-on with a password of spaces and a no-break space (U+00A0) and the port mapped, and checks the two warnings, that the daemon did not get a blank `PASEO_PASSWORD`, that port 6767 refuses another host, and that `/api/status` works through the ingress.

Decision (unattended release run): treating a blank password as none matches what users get with an empty option and the existing "Direct port without password" scenario. Trimming a password that has other characters is not part of this change: Paseo already trimmed it before 0.21.2, so nothing about it changes in this release.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ingress-web-ui`: MODIFIED requirement "Optional password-protected direct port": a password of only whitespace counts as no password, with a scenario for it.

## Impact

- `paseo/rootfs/etc/s6-overlay/scripts/init-paseo.sh` (shipped; released with the version bump of `bump-paseo-0-21-2` in the same PR).
- `paseo/DOCS.md`, `paseo/CHANGELOG.md`.
- `paseo/tests/direct-port/run.sh` (test only).
- `openspec/specs/ingress-web-ui/spec.md` (modified requirement, applied on archive).
