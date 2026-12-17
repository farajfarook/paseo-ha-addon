## Why

There is no new Paseo (0.21.5 is still the latest stable) and the Home Assistant `ha` CLI is current (6.1.1), but the GitHub CLI `gh` the image bundles for agents has a new release, 2.108.0 (2026-12-16), with two security fixes. The add-on pins 2.107.0, so agents only get it once the pin moves. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin `GH_CLI_VERSION` 2.108.0 in `paseo/build.yaml` and its `ARG` line in `paseo/Dockerfile`; add-on version `0.21.5-2` in `paseo/config.yaml` (Paseo is unchanged, so the revision goes up, AGENTS.md Rule 3).
- CHANGELOG entry naming the updated `gh`, its security fixes, what changes for users who sign in with `gh auth login` (expiring tokens), the unchanged bundled Paseo **0.21.5** and the Pi release current at release time (**1.10.0**).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes, AGENTS.md Rule 1.4 names `GH_CLI_VERSION` as a pin). There are no companion changes.

- `paseo-anchors.sh --check 0.21.5`: all ingress anchors present. `check-providers.sh 0.21.5`: providers `antigravity claude codex copilot fx goose hermes muse omp opencode pi`, hoplite excluded; the providers option matches. Both are unchanged from 0.21.5-1 because Paseo did not move.
- `gh` 2.108.0 release notes, compared with how the add-on uses `gh` (git's HTTPS credential helper for github.com and gist.github.com via `gh auth git-credential`, login state in `/data/home/.config/gh`, the start log reads the account offline with `gh config get -h github.com user`):
  - Security: `gh codespace cp` could treat a local source name starting with `-` as an `scp` option (GHSA-jxhj-jfw3-9f2v), and a committed manifest in a script extension could redirect `gh extension upgrade` into a different installed extension (GHSA-pm92-hqc9-6v6p). The add-on uses neither command; agents and users who do get the fixes. Named in the CHANGELOG.
  - `gh auth login` now requests expiring credentials by default (cli/cli#15108, pinned issue cli/cli#15361): a short-lived access token plus a refresh token that `gh` uses to replace both. Only new browser/device-flow sign-ins are affected; existing logins and `GH_TOKEN`/`GITHUB_TOKEN` (the add-on's `env_vars` route) are not. Checked against the add-on in the built image:
    - A refresh writes to gh's config directory, its state directory and, without `--insecure-storage`, the system keyring. The daemon (and so terminals and agents) runs with `HOME=/data/home`, `XDG_CONFIG_HOME=/data/home/.config` and `XDG_STATE_HOME=/data/home/.local/state`, all in the add-on's writable, persistent `/data`. There is no keyring in the container, so `gh` stores the login in its config directory as before.
    - Upstream recommends `gh` as git's credential helper so git never reuses an expired copy, and git 2.46 or newer. The add-on already sets `!/usr/local/bin/gh auth git-credential` for `https://github.com` (confirmed in the built image) and the image has git 2.54.1.
    - The start log's `gh config get -h github.com user` reads configuration only and does not touch tokens, so its `timeout 10` cannot interrupt a refresh. Unchanged output when not signed in (`could not find key "user"`, exit 1, which the script treats as not signed in).
    - Each refresh replaces the refresh token, so a Home Assistant backup made before the last refresh holds a refresh token that no longer works; after such a restore `gh` may ask for a new `gh auth login`. The CHANGELOG says so and names `gh auth login --no-expiring` (present in 2.108.0's `gh auth login --help`) for users who want a non-expiring token.
  - `gh skill install` and skill listing are faster (GraphQL batching); `gh event listen` gains the pull request comment-created event (GitHub Event Streams, preview, needs GitHub to enable the account). New behaviour only; named in the CHANGELOG.
  - Token refresh is protected against hung and interrupted exchanges (cli/cli#15360); docs and dependency bumps. `gh auth git-credential` and `gh config get` keep their interface.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (pin-only bump, `skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml`, `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.5-2`.
