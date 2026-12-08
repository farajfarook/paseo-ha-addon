## Why

Paseo 0.20.2 is out (stable, npm `latest`, tag `v0.20.2`). The add-on bundles 0.19.3, so it picks up the 0.20.0 minor release and the 0.20.1 and 0.20.2 patch releases at once: LaTeX math rendering, a fast workspace switcher, Command Center sub-lists, live daemon passwords, compressed WebSocket frames, a faster first load (languages, icons, Mermaid, terminal and file panels load on demand), agent-tool privilege checks, a fix for Docker installs failing to list Paseo's MCP tools (0.20.1) and a fix for supervised agents creating Pi or cross-provider agents (0.20.2).

`ha` 6.1.1 and `gh` 2.106.1 are already the latest releases. Pi 1.8.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.20.2 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.20.2-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.20.2** with its user-visible changes, the Claude Code minimum version, and the Pi release current at release time (**1.8.0**; installed on start when selected, not bundled in the image).

The bump itself does not change the add-on's specified behaviour (AGENTS.md Rule 1.4). Two companion changes ship in the same PR: `fix-provider-check-mode-ids` (CI provider check, tooling only) and `own-daemon-password` (the add-on removes a daemon password set in the Paseo app, with an `ingress-web-ui` spec delta). Checks:

- `paseo-anchors.sh --check 0.20.2`: all ingress anchors present. `--diff 0.19.3 0.20.2` moves `bundle: "/_expo/ string literals` 3 → 12 and lists two new root-absolute paths in `index.html`. Reviewed: 0.20.0 splits the web app into a Metro runtime (`__expo-metro-runtime-*.js`), a shared chunk (`__common-*.js`) and the entry bundle, which `index.html` now loads as three `<script>` tags, and moves languages, KaTeX, Mermaid/HTML, the terminal pane and file panels into 22 lazy chunks listed in the entry bundle's `paths` map. Every one of these strings starts with `"/_expo/`, which the existing `sub_filter '"/_expo/'` rule prefixes; the KaTeX font URLs moved into the lazy `katex-styles` chunk as `"/assets/...`, covered by the existing `"/assets/` rule (JavaScript responses are filtered). Served through the mock ingress, the three `index.html` scripts and all 22 lazy chunks carry the prefix and load (200, `application/javascript`), none of them contains an unprefixed `"/_expo/`, `"/assets/` or `` `/assets/ `` literal, and the KaTeX fonts load as `font/woff2`. `shim.js`, `nginx/paseo.conf.tpl` and `render.js` need no change; `server/web-ui.js` (the connection hint) is byte-identical. The ingress browser suite passes (14 browser checks).
- `check-providers.sh 0.20.2` (with `fix-provider-check-mode-ids`): the providers option matches (hoplite excluded on purpose). The built-in plugin list only adds `omp-usage-source`, a usage source, not a provider.
- `npm pack` diff of `@getpaseo/server` 0.19.3 → 0.20.2: the `PASEO_*` names the server reads only gain `PASEO_DESKTOP_SANDBOX_REASON` and `PASEO_LINK_SCHEME` (desktop app); every name the add-on sets is still read. `PASEO_PASSWORD` is still hashed at start and now marks the password as managed by the environment. The new password limiter paces failed attempts (no lockout). WebSocket compression is an application-level codec inside binary frames, negotiated in the hello, so nginx and the Home Assistant ingress proxy pass it through unchanged. Runtime dependencies are pinned to exact versions; the Node engine stays `>=22.16.0` (image: Node 24.22.3).
- `@getpaseo/cli` 0.19.3 → 0.20.2: the only new option is `--remove` on `paseo daemon set-password`; `paseo daemon run/stop/restart/status/config` and `paseo provider ls` are unchanged.
- Release notes: one breaking change (Claude Code 2.1.326 or later for Claude sessions with MCP servers): met, because `20-providers.sh` has no `PACKAGE_HOLD` for Claude Code and installs the latest stable on start (npm `latest` 2.1.337). One changed default (new worktrees start from the remote-tracking default branch) needs nothing from the add-on. Live daemon passwords are handled by `own-daemon-password`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4). The spec delta for the daemon password is in `own-daemon-password`.

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.20.2-1`.
