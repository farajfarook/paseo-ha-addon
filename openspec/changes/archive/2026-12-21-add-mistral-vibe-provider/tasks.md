# Tasks

## 1. Investigation
- [x] 1.1 Confirm the cause of the provider-check failure: Paseo 0.22.2 bundles `mistral-vibe-provider` (`id: "mistral-vibe"`, `command: ["vibe-acp"]`, no `requiresConfiguration`), and without an override Paseo lists it Enabled in the add-on
- [x] 1.2 Run Mistral Vibe's real installer in the add-on image: with the HA wheel index it installs a broken 2.0.2; without it 3.2.7 installs and `vibe-acp --version` answers; find where it writes by default (`~/.local/bin`, `~/.local/share/uv`, `~/.config/uv`) and the uv variables that keep everything in the provider directory
- [x] 1.3 Check aarch64 without emulation: PyPI has no musllinux aarch64 wheel for `mistral-vibe`/`mistralai-vibe-harness`; `uv pip compile --python-platform aarch64-unknown-linux-musl --only-binary :all:` fails, x86_64 succeeds; the sdist needs maturin and Rust
- [x] 1.4 Check that Mistral Vibe has no self-update and Paseo's plugin offers no in-app update

## 2. Providers hook and option
- [x] 2.1 `20-providers.sh`: add `mistral-vibe` to `ALL_PROVIDERS`, `PROVIDER_BIN` (`vibe-acp`), `PROVIDER_KIND` (script), `PROVIDER_BIN_DIR`, `PROVIDER_CLI_SUBDIR` (`bin`), `SCRIPT_URL`, `SCRIPT_SHELL` and `SCRIPT_ENV` (uv locations, no HA index, PATH); header comments
- [x] 2.2 `20-providers.sh`: `PROVIDER_ARCHES`, `provider_arch_ok`, `PASEO_HA_TEST_ARCH`; skip, warn and remove a leftover directory on another architecture
- [x] 2.3 `paseo/config.yaml`: `mistral-vibe` in the `providers` enum and the add-on description
- [x] 2.4 `paseo/translations/en.yaml`: name Mistral Vibe in the `providers` description
- [x] 2.5 `.github/scripts/check-providers.sh`: comment names Mistral Vibe; the check passes for 0.22.2

## 3. Documentation
- [x] 3.1 `paseo/DOCS.md`: intro, options row, Agent providers section and table, "Which versions are installed" (layout, size, update by deleting the directory, `~/.vibe` kept, amd64 only), login step, credentials, troubleshooting rows, unknown-provider list, known limitations
- [x] 3.2 `paseo/README.md`, root `README.md`, `SECURITY.md`, bug report template: list Mistral Vibe (twelve agents, amd64 only, update path, no HA skill and MCP tools)

## 4. Tests
- [x] 4.1 `paseo/tests/providers/run.sh`: stub installer handles Mistral Vibe; all-provider assertions include `mistral-vibe`; install, stamp, summary, PATH, installer exit 0, deselection (directory removed, `/data/home/.vibe` kept), reinstall after deleting the directory, aarch64 skip
- [x] 4.2 Negative checks: the providers test fails a hook that keeps the HA index variables, drops a uv location, skips the architecture check or deletes `/data/home/.vibe` on deselection (Hermes and Mistral Vibe stay selected until the step that deselects them, after their home fixtures exist)
- [x] 4.3 shellcheck and `bash -n` on the hook and the test; providers suite passes on the built image
- [x] 4.4 Live check on the built image with `providers: [pi, mistral-vibe]`: the real installer runs through the hook, the start log names `mistral-vibe vibe-acp 3.2.7`, nothing is written to `~/.local` or `~/.config/uv`, `paseo provider ls` lists it Enabled, a `paseo run --provider mistral-vibe` turn against a local OpenAI-compatible mock completes (`PONG`), `MISTRAL_API_KEY` in `env_vars` makes it `available`; with `providers: [pi]` the directory is removed and `/data/home/.vibe` kept; with `PASEO_HA_TEST_ARCH=aarch64` nothing is downloaded and it stays disabled
