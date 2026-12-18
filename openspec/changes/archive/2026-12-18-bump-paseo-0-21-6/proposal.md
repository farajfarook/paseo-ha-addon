## Why

Paseo 0.21.6 is out (stable, npm `latest`, tag `v0.21.6`). It is a bug-fix release: Paseo no longer fails to start when a saved workspace label has an unsupported color (it falls back to violet and keeps the label's name and assignments), voice mode no longer drops spoken replies that arrive while the user is talking or after a turn with an empty transcript, the web terminal no longer leaks palette color query replies into programs such as Pi, Claude Code terminals with agent hooks no longer stay marked as working at permission or question dialogs, `Cmd+/`/`Ctrl+/` toggles comments in the file editor, Codex steered follow-ups no longer appear twice and its web search rows show results, OMP turns no longer get stuck running, OpenCode keeps step token updates, `paseo run --output-schema` works with plugin providers such as Muse, leftover archived worktree folders no longer show up in **Projects** suggestions, and GitLab/Gitea merge request refresh errors name the unexpected response field. The add-on bundles Paseo 0.21.5, so users only get these once the pin moves.

`ha` 6.1.1 and `gh` 2.108.0 are already the latest releases. Pi 1.10.0 is the latest stable Pi (installed on start when selected, not bundled).

## What Changes

- Pin Paseo 0.21.6 in `paseo/build.yaml` and both `ARG PASEO_VERSION` lines of `paseo/Dockerfile`; add-on version `0.21.6-1` in `paseo/config.yaml`.
- CHANGELOG entry naming the bundled Paseo **0.21.6** with its user-visible highlights and the Pi release current at release time (**1.10.0**; installed on start when selected, not bundled in the image).

The bump does not change the add-on's specified behaviour (nothing under `paseo/rootfs/` changes; AGENTS.md Rule 1.4). There are no companion changes. Checks:

- `paseo-anchors.sh --diff 0.21.5 0.21.6`: anchors unchanged (only the entry bundle `index-<hash>.js` name in `index.html` moved; the `__expo-metro-runtime` and `__common` chunks are unchanged). `--check 0.21.6`: all ingress anchors present.
- `check-providers.sh 0.21.6`: the providers option matches (hoplite excluded on purpose). The built-in plugin directory list is identical.
- `npm pack` diff of `@getpaseo/server` 0.21.5 → 0.21.6: `dist/server/server/web-ui.js` is byte-identical and the `PASEO_*` names the server reads are identical. Server changes are in the plugin and ACP providers (structured output fallback), the Claude, Codex, OMP, OpenCode and Pi providers, project suggestions (leftover worktree folders under Paseo's own worktrees root; the add-on sets no worktrees root), the voice session, the workspace label catalog store (an unknown stored color now falls back instead of failing the parse), the GitLab/Gitea forge CLI error messages and the Claude terminal agent hook. `@getpaseo/cli` 0.21.5 → 0.21.6: the command and option surface is identical, so `paseo daemon run/stop/restart/status/config/set-password`, `paseo project` and `paseo provider ls` are unchanged.
- Release notes: no breaking, removed, changed, `### Notes` or `### Security` entries.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`, AGENTS.md Rule 1.4).

## Impact

- `paseo/build.yaml`, `paseo/Dockerfile`, `paseo/config.yaml` (`version`), `paseo/CHANGELOG.md`.
- Published images `ghcr.io/farajfarook/{amd64,aarch64}-addon-paseo:0.21.6-1`.
