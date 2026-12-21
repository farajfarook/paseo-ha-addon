## Why

Paseo 0.22.2 bundles a new plugin provider, Mistral Vibe (`dist/server/builtin-plugins/mistral-vibe-provider/server/provider.ts`: `id: "mistral-vibe"`, `command: ["vibe-acp"]`, no `requiresConfiguration`; the plugin requires Paseo >= 0.22.0-beta.1). The `providers` option must list exactly the pinned Paseo's providers minus the excluded ones, so with the 0.22.2 pin `check-providers.sh` fails until the add-on offers it or excludes it:

```
Paseo 0.22.2 plugin providers:      antigravity fx goose hermes hoplite mistral-vibe muse
add-on schema providers:            antigravity claude codex copilot fx goose hermes muse omp opencode pi
ERROR: the providers option in paseo/config.yaml does not match Paseo 0.22.2's providers
```

It cannot be excluded like Hoplite: Paseo registers Mistral Vibe without configuration, so it would be offered anyway. In the 0.22.2 image without this change, `paseo provider ls` lists `mistral-vibe` as **Enabled** (no override), the only provider the add-on's selection does not control. It can run inside the add-on, so it is supported like the other vendor-installed providers:

- It is open source (Apache-2.0, `mistralai/mistral-vibe`), not a sponsored service; it sends model requests to Mistral (sign-in with `vibe --setup` or `MISTRAL_API_KEY`) or to a provider configured in `~/.vibe/config.toml`.
- It is a Python package on PyPI, not on npm. Its documented installer (`curl -LsSf https://mistral.ai/vibe/install.sh | bash`) installs a pinned, checksummed uv release and runs `uv tool install mistral-vibe` on a uv-managed Python 3.14. On Alpine uv picks the musl Python (`cpython-3.14.6-linux-x86_64-musl`) and the `musllinux_1_2_x86_64` wheels Mistral publishes.
- Checked in the add-on image (Paseo 0.22.2, x86_64): with the base image's `UV_EXTRA_INDEX_URL`/`PIP_EXTRA_INDEX_URL` set, uv resolves `mistral-vibe` 2.0.2 from Home Assistant's wheel index and both commands fail to import (`ImportError: cannot import name 'streamablehttp_client'`). With both unset it installs 3.2.7 (the latest, above the plugin's minimum 3.2.5) in about 10-30 s, about 630 MB (uv 62 MB, Python 90 MB, tool environment 475 MB).
- By default the installer writes to `~/.local/bin` (uv, the commands, a `python3.14` link), `~/.local/share/uv` (tools, Python) and `~/.config/uv/uv-receipt.json`. The hook points every location into `/data/agents/bin/mistral-vibe` so deselection removes exactly what was installed: `UV_UNMANAGED_INSTALL` (uv without a receipt or profile edits), `UV_TOOL_DIR`, `UV_TOOL_BIN_DIR` (`bin`: `vibe`, `vibe-acp`, `vibe-app-server`), `UV_PYTHON_INSTALL_DIR`, `UV_PYTHON_INSTALL_BIN=0` (no `~/.local/bin` link) and `UV_NO_CACHE=1` (no persistent cache). The commands' directory is put first on the installer's PATH so its final check finds the new `vibe` and it exits 0. Checked through the hook: nothing is written to `~/.local` or `~/.config/uv`.
- Through the hook (`providers: [pi, mistral-vibe]`, real download): `Installed provider mistral-vibe: vibe-acp 3.2.7`, `Providers: pi 1.10.0, mistral-vibe vibe-acp 3.2.7`, the daemon PATH starts with `/data/agents/bin/mistral-vibe/bin`, `paseo provider ls` lists it Enabled and `error` until signed in. With `~/.vibe/config.toml` pointing a model at a local OpenAI-compatible mock, `paseo run --provider mistral-vibe` completed with `PONG` and the provider became `available` with modes Ask, Accept Edits, Auto Approve. With `providers: [pi]` the directory was removed, `/data/home/.vibe` kept and Paseo lists it Disabled.
- Mistral Vibe has no update command (its source has no self-update; the installer's update path needs the same uv locations), and Paseo's plugin offers no in-app update (`hasUpdate: false`). The add-on's existing rule covers it without new code: a selected script provider whose CLI does not run is installed again. So deleting `/data/agents/bin/mistral-vibe` and restarting installs the latest release; DOCS.md says so.
- **aarch64:** Mistral publishes `mistral-vibe` 3.2.7 and `mistralai-vibe-harness` 0.1.49 wheels for `musllinux_1_2_x86_64` but not for aarch64 musl (only `manylinux_2_28_aarch64`, glibc). `uv pip compile` for `aarch64-unknown-linux-musl` with `--only-binary :all:` fails on `mistral-vibe`; without it uv would build the sdist with maturin, which needs a Rust toolchain the image does not have (the same compile for `x86_64-unknown-linux-musl` succeeds). Running the installer there would fail on every start after downloading uv and Python. The hook therefore gains `PROVIDER_ARCHES`: a provider listed there is only installed on those architectures (Mistral Vibe: `x86_64`); elsewhere it is not downloaded, any directory from another machine is removed, it stays disabled and the log says why. Checked live with `PASEO_HA_TEST_ARCH=aarch64` (a new test seam): warning logged, nothing downloaded, Paseo lists it Disabled.

## What Changes

- `paseo/rootfs/etc/paseo-ha/init.d/20-providers.sh`: add `mistral-vibe` to `ALL_PROVIDERS` as a script provider: binary `vibe-acp`, directory `/data/agents/bin/mistral-vibe`, CLI subdirectory `bin`, installer `https://mistral.ai/vibe/install.sh` run with `bash` and the uv environment above without `UV_EXTRA_INDEX_URL`/`PIP_EXTRA_INDEX_URL`. New `PROVIDER_ARCHES` map (`mistral-vibe` → `x86_64`), `provider_arch_ok`, the `PASEO_HA_TEST_ARCH` seam and the warning `Provider <id> has no build for <arch> that runs on this image (only for <arches>)`. Header comments.
- `paseo/config.yaml`: `mistral-vibe` in the `providers` enum and the add-on description; default stays `[pi]`.
- `paseo/translations/en.yaml`: the `providers` description names Mistral Vibe (amd64 only), its size and how it is updated.
- `paseo/DOCS.md`: intro, options row, Agent providers section (six bundled plugin providers; Mistral Vibe registered by Paseo on its own) and table row, a "Which versions are installed" bullet (layout, size, no self-update, delete-and-restart to update, `~/.vibe` kept, amd64 only), login step (`vibe --setup`), credentials list (`~/.vibe`), troubleshooting rows (install failure list, the new architecture warning), unknown-provider list, known limitation (no HA setup for Mistral Vibe).
- `paseo/tests/providers/run.sh`: the stub installer handles Mistral Vibe (every uv location inside the provider directory, HA index variables unset, the commands on the installer's PATH); all-provider assertions include `mistral-vibe`; checks for install, stamp, summary, daemon PATH, installer exit 0, deselection (directory removed, `/data/home/.vibe` kept), reinstall after deleting the directory, and the aarch64 skip (no download, directory removed, not stamped, disabled).
- `.github/scripts/check-providers.sh`: comment only; the check passes for 0.22.2 and still fails for the option without `mistral-vibe`.
- `paseo/README.md` and the root `README.md` (twelve agents, amd64 only, update path, no HA skill/MCP), `SECURITY.md` and the bug report template list Mistral Vibe (exempt from Rule 1, updated for consistency).
- Spec delta for `agent-providers`: MODIFIED "Provider selection option" (`mistral-vibe`, a plugin provider registered without configuration is still controlled by the override), "Paseo providers follow the selection" (Mistral Vibe among the disabled), "Vendor-installed providers" (installer pointed into the provider directory, no HA index, delete-and-restart update; scenarios); ADDED "Providers limited to some architectures".

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `agent-providers`: MODIFIED requirements "Provider selection option", "Paseo providers follow the selection" and "Vendor-installed providers"; ADDED requirement "Providers limited to some architectures".

## Impact

- `paseo/rootfs/etc/paseo-ha/init.d/20-providers.sh` and `paseo/config.yaml` (shipped; released with the version bump of the `bump-paseo-0-22-2` change in the same PR).
- `paseo/translations/en.yaml`, `paseo/DOCS.md`, `paseo/README.md`, `paseo/tests/providers/run.sh`, `.github/scripts/check-providers.sh`, plus the exempt repo docs above.
- Users who select `mistral-vibe` on amd64 get a ~630 MB install into `/data/agents/bin/mistral-vibe` on the next start and sign in with `vibe --setup` in a Paseo terminal or `MISTRAL_API_KEY` in `env_vars`. On aarch64 it stays disabled with a warning. Users who do not select it see Mistral Vibe listed as disabled in Paseo (without this change Paseo 0.22.2 would list it enabled and not installed). Other providers are unchanged.
