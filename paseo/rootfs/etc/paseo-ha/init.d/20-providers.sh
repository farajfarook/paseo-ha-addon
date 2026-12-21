#!/usr/bin/env bash
# shellcheck shell=bash
# shellcheck disable=SC2034  # the record arrays are read and written through namerefs
# ==============================================================================
# 20-providers: make the installed agent CLIs and the providers enabled in Paseo
# match the `providers` option.
#
#  1. Install the CLI of every selected provider, Pi included, persistently under
#     /data/agents, and uninstall the CLI of every deselected one. Home/credential
#     directories are never touched. No provider is baked into the image; Pi is
#     installed here like the rest. A provider is installed either from npm (the
#     default) or by its vendor's installer script (`PROVIDER_KIND` = script),
#     because Muse Code, Antigravity, fx, goose, Hermes and Mistral Vibe are not
#     published to npm (goose's npm package only carries a glibc binary, which
#     the Alpine image cannot run). A provider whose vendor publishes no build
#     for the machine's architecture that runs on Alpine (`PROVIDER_ARCHES`) is
#     not downloaded there; it stays disabled.
#  2. Set agents.providers.<id>.enabled in the persisted Paseo config for all
#     twelve providers: true only if the provider is selected and its CLI runs.
#     Paseo resolves the providers its bundled plugins register through the same
#     per-provider override, so one mechanism covers both kinds. A plugin
#     provider that Paseo only registers once it is configured (fx, goose,
#     hermes) is registered by that override too, enabled or not.
#
# - Each start looks up `<package>@latest` in the npm registry. A prerelease on
#   the latest tag is ignored. PACKAGE_HOLD pins a package instead of the lookup.
# - Reinstall only when the selected set or the resolved versions change
#   (stamp file /data/agents/.paseo-ha-providers.stamp, lines `id=name@ver ...`).
# - A script provider is installed into its own directory under
#   /data/agents/bin and never looked up in the registry: the vendor's installer
#   runs once, and the CLI updates itself afterwards (goose's musl build cannot;
#   running its installer again updates it). Each start records the version the
#   CLI reports, and nothing is downloaded while it answers.
# - No registry: an installed provider keeps its version; a missing one stays
#   disabled and is retried on the next start.
# - An upgrade whose CLI fails --version is rolled back to the stamped version and
#   recorded in /data/agents/.paseo-ha-providers.failed, so that exact version is
#   not downloaded again. A newer release is tried normally. Script providers have
#   no version to blame, so they are only ever retried.
# - Failures are logged per provider and never abort startup. Each install is capped
#   at PASEO_HA_PROVIDER_INSTALL_TIMEOUT seconds (default 600; a script provider
#   may have a longer cap of its own in SCRIPT_TIMEOUT, which the variable
#   overrides when set) and each --version check at 60 s, so a hung registry,
#   install script or CLI counts as a failure instead of blocking the daemon.
# - Test seams: PASEO_HA_TEST_FAIL_INSTALL="id,id" makes those installs fail;
#   PASEO_HA_TEST_FAIL_SPEC="name@ver,..." makes installs of those exact specs fail;
#   PASEO_HA_TEST_LATEST="name=ver,..." replaces the registry lookup for those
#   packages; PASEO_HA_TEST_SCRIPT_URL="<url|path>" replaces the vendor installer
#   for every script provider (a readable local path skips the download);
#   PASEO_HA_TEST_OFFLINE=1 makes every other lookup fail;
#   PASEO_HA_TEST_ARCH=<uname -m> replaces the machine architecture.
# ==============================================================================

AGENTS_DIR="${PASEO_HA_DATA}/agents"
STAMP="${AGENTS_DIR}/.paseo-ha-providers.stamp"
FAILED="${AGENTS_DIR}/.paseo-ha-providers.failed"
BIN_DIR="${AGENTS_DIR}/node_modules/.bin"
SCRIPT_DIR="${AGENTS_DIR}/bin"
LOOKUP_TIMEOUT="${PASEO_HA_PROVIDER_LOOKUP_TIMEOUT:-20}"   # seconds per package
INSTALL_TIMEOUT="${PASEO_HA_PROVIDER_INSTALL_TIMEOUT:-600}"  # seconds per provider install (npm and its scripts)
INSTALL_TIMEOUT_SET="${PASEO_HA_PROVIDER_INSTALL_TIMEOUT:+1}"  # set: that cap applies to every provider

# Every provider Paseo supports, in `providers` option order.
ALL_PROVIDERS=(claude codex copilot opencode pi omp muse antigravity fx goose hermes mistral-vibe)

# npm packages per provider (space separated, the CLI's own package last).
# Only used for npm-installed providers; a script provider has no package.
declare -A PROVIDER_PKGS=(
  [claude]="@anthropic-ai/claude-code"
  [codex]="@openai/codex"
  [copilot]="@github/copilot"
  [opencode]="opencode-ai"
  [pi]="@earendil-works/pi-coding-agent"
  [omp]="bun @oh-my-pi/pi-coding-agent"
)
# Binary that proves the provider works (run with --version).
declare -A PROVIDER_BIN=(
  [claude]="claude"
  [codex]="codex"
  [copilot]="copilot"
  [opencode]="opencode"
  [pi]="pi"
  [omp]="omp"
  [muse]="muse"
  [antigravity]="agy"
  [fx]="fx"
  [goose]="goose"
  [hermes]="hermes"
  [mistral-vibe]="vibe-acp"
)
# Install path per provider: "npm" (the default) or "script" (vendor installer).
declare -A PROVIDER_KIND=(
  [muse]="script"
  [antigravity]="script"
  [fx]="script"
  [goose]="script"
  [hermes]="script"
  [mistral-vibe]="script"
)
# Where the CLI lives. npm providers share the npm bin dir; a script provider gets
# a directory of its own, so uninstalling it removes exactly the files the vendor
# installer wrote and nothing of another provider's.
declare -A PROVIDER_BIN_DIR=(
  [muse]="${SCRIPT_DIR}/muse"
  [antigravity]="${SCRIPT_DIR}/antigravity"
  [fx]="${SCRIPT_DIR}/fx"
  [goose]="${SCRIPT_DIR}/goose"
  [hermes]="${SCRIPT_DIR}/hermes"
  [mistral-vibe]="${SCRIPT_DIR}/mistral-vibe"
)
# The CLI's directory inside the provider directory, when it is not the provider
# directory itself. Hermes' installer clones its source checkout (into
# hermes-agent, so its staging directory stays inside the provider directory too)
# and publishes the command in the checkout's .hermes/bin. Mistral Vibe's commands
# (vibe, vibe-acp) are uv tool entry points, published in the bin directory the
# hook gives uv.
declare -A PROVIDER_CLI_SUBDIR=(
  [hermes]="hermes-agent/.hermes/bin"
  [mistral-vibe]="bin"
)
# Vendor installers for the script providers: the installer is downloaded and run
# once into the provider's own directory, and the CLI updates itself afterwards.
declare -A SCRIPT_URL=(
  [muse]="https://dev.meta.ai/install.sh"
  [antigravity]="https://antigravity.google/cli/install.sh"
  [fx]="https://fx.sh/setup.sh"
  [goose]="https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh"
  [hermes]="https://hermes-agent.nousresearch.com/install.sh"
  [mistral-vibe]="https://mistral.ai/vibe/install.sh"
)
# Shell the vendor documents for running the installer, and the extra arguments and
# environment variables that put it in our directory (the vendors disagree on how).
# SCRIPT_ENV is handed to env(1) in front of the installer, so it can also unset a
# variable with `-u NAME`.
# Muse Code's installer is a bash script despite the documentation's `| sh`, and
# Alpine's /bin/sh (busybox) would fail on it. fx's installer downloads a
# statically linked binary (x86_64 and aarch64), so it runs on the musl images.
# goose's installer picks its musl build when bash reports a musl OSTYPE (as on
# Alpine); CONFIGURE=false skips its interactive `goose configure` step. That
# portable build has no `goose update`, so goose is updated by running its
# installer again (DOCS.md).
# Hermes' installer clones its source, then fetches uv, a musl Python, Node.js and
# its locked Python dependencies into its own tool store under ~/.hermes (on
# musl, from musllinux wheels). --non-interactive skips its setup prompts;
# --skip-browser and --skip-computer-use leave out the Chromium and cua-driver
# tools, which have no musl builds and no desktop to drive here. The HA base
# image sets UV_EXTRA_INDEX_URL/PIP_EXTRA_INDEX_URL to Home Assistant's musllinux
# wheel index, which breaks the installer's hash-locked `uv sync` (uv only takes
# a package from the first index that has it), so the installer runs without
# them (`env -u`). `hermes update` isolates its own syncs and works with them set.
# Mistral Vibe's installer installs uv (a pinned, checksummed release) and then
# `uv tool install mistral-vibe` on a uv-managed Python 3.14 (musl). Every uv
# location is pointed into the provider directory: uv itself (UV_UNMANAGED_INSTALL:
# no receipt and no shell profile edits), the tool environment, its commands and
# the Python it runs on (without the python3.14 link uv would add to ~/.local/bin);
# the download cache is temporary. It also needs to run without the HA wheel index:
# with it, uv resolves an old mistral-vibe (2.0.2) whose commands fail to import.
# The commands' directory goes on the installer's PATH so it finds the new `vibe`
# and exits 0. Mistral Vibe does not update itself; removing its directory and
# restarting installs the latest release (DOCS.md).
declare -A SCRIPT_SHELL=(
  [muse]="bash"
  [antigravity]="bash"
  [fx]="bash"
  [goose]="bash"
  [hermes]="bash"
  [mistral-vibe]="bash"
)
declare -A SCRIPT_ARGS=(
  [antigravity]="--dir ${PROVIDER_BIN_DIR[antigravity]}"
  [hermes]="--dir ${PROVIDER_BIN_DIR[hermes]}/hermes-agent --non-interactive --skip-browser --skip-computer-use"
)
declare -A SCRIPT_ENV=(
  [muse]="MUSE_INSTALL_DIR=${PROVIDER_BIN_DIR[muse]}"
  [fx]="FX_INSTALL_DIR=${PROVIDER_BIN_DIR[fx]}"
  [goose]="GOOSE_BIN_DIR=${PROVIDER_BIN_DIR[goose]} CONFIGURE=false"
  [hermes]="-u UV_EXTRA_INDEX_URL -u PIP_EXTRA_INDEX_URL"
  [mistral-vibe]="-u UV_EXTRA_INDEX_URL -u PIP_EXTRA_INDEX_URL UV_UNMANAGED_INSTALL=${PROVIDER_BIN_DIR[mistral-vibe]}/uv UV_TOOL_DIR=${PROVIDER_BIN_DIR[mistral-vibe]}/tools UV_TOOL_BIN_DIR=${PROVIDER_BIN_DIR[mistral-vibe]}/bin UV_PYTHON_INSTALL_DIR=${PROVIDER_BIN_DIR[mistral-vibe]}/python UV_PYTHON_INSTALL_BIN=0 UV_NO_CACHE=1 PATH=${PROVIDER_BIN_DIR[mistral-vibe]}/bin:${PROVIDER_BIN_DIR[mistral-vibe]}/uv:${PATH}"
)
# Machine architectures (`uname -m`) a provider can be installed on, when not all
# of them. Mistral Vibe publishes a musl (Alpine) build for x86_64 only: on
# aarch64 uv would fall back to its source package, which needs a Rust toolchain
# the image does not have, so the install could only fail, on every start.
declare -A PROVIDER_ARCHES=(
  [mistral-vibe]="x86_64"
)
ARCH="${PASEO_HA_TEST_ARCH:-$(uname -m)}"
# Install time cap per script provider, in seconds, when it needs more than
# INSTALL_TIMEOUT. Hermes downloads ~1 GB of runtime and dependencies and builds
# its terminal and web UIs on first install (about 2 minutes on a fast x86_64
# host; slower hosts and connections take longer).
declare -A SCRIPT_TIMEOUT=(
  [hermes]=1800
)
# Maintainer hold: package name -> exact version installed instead of `latest`.
# Empty by default. Use it when a new agent release breaks with the pinned Paseo.
declare -A PACKAGE_HOLD=(
)

mkdir -p "${AGENTS_DIR}"
[[ -f "${AGENTS_DIR}/package.json" ]] || echo '{"name":"paseo-ha-agents","private":true}' > "${AGENTS_DIR}/package.json"

# Selected providers (known IDs only, unique).
declare -A SELECTED=()
while IFS= read -r name; do
  [[ -z "${name}" ]] && continue
  if [[ -z "${PROVIDER_BIN[${name}]:-}" ]]; then
    ph_log_warn "Unknown provider '${name}' in providers option; ignoring"
    continue
  fi
  SELECTED["${name}"]=1
done < <(ph_opt_list providers)

# Stamp and failed-upgrade records: id -> specs. For an npm provider the specs are
# its npm specs; for a script provider it is `<bin>@<the version its CLI reports>`,
# which may contain spaces (Muse Code answers "Muse Code 1.4.4 (1.4.4-R5419.1)").
# Only the npm path parses a spec, and the uninstall path does not need one.
declare -A STAMPED=() BAD=()
read_records() { # read_records <file> <array name>
  local -n into="$2"
  local id specs
  [[ -f "$1" ]] || return 0
  while IFS='=' read -r id specs || [[ -n "${id}" ]]; do   # last line has no newline
    [[ -n "${id}" ]] && into["${id}"]="${specs}"
  done < "$1"
}
read_records "${STAMP}" STAMPED
read_records "${FAILED}" BAD

npm_pkg_name() { # strip the trailing @version from an npm spec
  local spec="$1"
  printf '%s' "${spec%@*}"
}

# in_csv <value> <comma list> -> true when value is one of the items.
in_csv() { [[ ",$2," == *",$1,"* ]]; }

# provider_arch_ok <id> -> true when the provider can be installed on this machine.
provider_arch_ok() {
  [[ -z "${PROVIDER_ARCHES[$1]:-}" ]] || [[ " ${PROVIDER_ARCHES[$1]} " == *" ${ARCH} "* ]]
}

# provider_is_script <id> -> true when the CLI comes from a vendor installer.
provider_is_script() { [[ "${PROVIDER_KIND[$1]:-npm}" == "script" ]]; }

# provider_bin_dir <id> -> the provider's own directory (npm providers share the
# npm bin dir). A script provider's directory is emptied before its installer
# runs and removed on deselection.
provider_bin_dir() { printf '%s' "${PROVIDER_BIN_DIR[$1]:-${BIN_DIR}}"; }

# provider_cli_dir <id> -> the directory the provider's CLI lives in: the
# provider directory, or a subdirectory of it (PROVIDER_CLI_SUBDIR).
provider_cli_dir() {
  local dir
  dir="$(provider_bin_dir "$1")"
  [[ -n "${PROVIDER_CLI_SUBDIR[$1]:-}" ]] && dir+="/${PROVIDER_CLI_SUBDIR[$1]}"
  printf '%s' "${dir}"
}

# npm_uninstall <specs...> -> remove the packages (names only), quietly.
npm_uninstall() {
  local spec names=()
  for spec in "$@"; do names+=("$(npm_pkg_name "${spec}")"); done
  npm uninstall --prefix "${AGENTS_DIR}" --no-audit --no-fund "${names[@]}" >/dev/null 2>&1
}

# provider_bin <id> -> prints the CLI path when it is installed, else fails.
provider_bin() {
  local bin
  bin="$(provider_cli_dir "$1")/${PROVIDER_BIN[$1]}"
  [[ -x "${bin}" ]] || return 1
  printf '%s' "${bin}"
}

# provider_version <id> -> prints the CLI's first --version line (fails when the
# CLI is missing, exits non-zero or prints nothing). The provider's own directory
# directory goes first on PATH: an npm CLI wrapper looks up its runtime (bun, node)
# there.
provider_version() {
  local bin out
  bin="$(provider_bin "$1")" || return 1
  out="$(timeout -k 5 60 env PATH="$(provider_cli_dir "$1"):${PATH}" "${bin}" --version 2>/dev/null)" || return 1
  # The first non-blank line, without surrounding blanks: goose prints its version
  # with a leading space.
  out="$(printf '%s\n' "${out}" | grep -m1 '[^[:space:]]')" || return 1
  out="${out#"${out%%[![:space:]]*}"}"
  out="${out%"${out##*[![:space:]]}"}"
  [[ -n "${out}" ]] || return 1
  printf '%s\n' "${out}"
}

# provider_runs <id> -> true when the provider's CLI answers --version.
provider_runs() { provider_version "$1" >/dev/null 2>&1; }

# provider_uninstall <id> <specs> -> remove the provider's CLI files: the whole
# directory for a script provider, the npm packages otherwise.
provider_uninstall() {
  local id="$1" specs="$2"
  if provider_is_script "${id}"; then
    rm -rf "$(provider_bin_dir "${id}")"
  else
    # shellcheck disable=SC2086  # specs is a space-separated list
    npm_uninstall ${specs}
  fi
}

# resolve_pkg <name> -> prints <name>@<version> for the held or latest stable
# version; fails when the registry can't answer or `latest` is a prerelease.
resolve_pkg() {
  local name="$1" ver="" item
  if [[ -n "${PACKAGE_HOLD[${name}]:-}" ]]; then
    ver="${PACKAGE_HOLD[${name}]}"
  else
    local IFS=','
    for item in ${PASEO_HA_TEST_LATEST:-}; do
      [[ "${item%=*}" == "${name}" ]] && ver="${item##*=}"
    done
    unset IFS
    if [[ -z "${ver}" ]]; then
      [[ -n "${PASEO_HA_TEST_OFFLINE:-}" ]] && return 1
      ver="$(timeout "${LOOKUP_TIMEOUT}" npm view "${name}@latest" version \
               --fetch-retries=0 --fetch-timeout=$(( LOOKUP_TIMEOUT * 1000 )) 2>/dev/null | tail -n1)"
    fi
    if [[ ! "${ver}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      [[ -n "${ver}" ]] && ph_log_warn "Latest ${name} is ${ver}, not a stable release; not installing it" >&2
      return 1
    fi
  fi
  printf '%s@%s' "${name}" "${ver}"
}

# install_specs <id> <specs> -> npm install and check --version; output in $log.
install_specs() {
  local id="$1" specs="$2" spec
  for spec in ${specs}; do
    in_csv "${spec}" "${PASEO_HA_TEST_FAIL_SPEC:-}" && { echo "test seam: ${spec} fails" >"${log}"; return 1; }
  done
  in_csv "${id}" "${PASEO_HA_TEST_FAIL_INSTALL:-}" && { echo "test seam: ${id} fails" >"${log}"; return 1; }
  # shellcheck disable=SC2086  # specs is a space-separated list
  timeout -k 10 "${INSTALL_TIMEOUT}" npm install --prefix "${AGENTS_DIR}" --no-audit --no-fund --omit=dev --fetch-retries=1 --fetch-timeout=60000 ${specs} >"${log}" 2>&1 \
    && provider_version "${id}" >>"${log}" 2>&1
}

# install_script <id> -> download and run the vendor's installer into the
# provider's own directory, then require the CLI to answer --version. The
# directory is emptied first, so a partial download or an older vendor layout
# cannot be mistaken for a working install. A non-zero exit from the installer
# only counts against it when the CLI does not run afterwards: a vendor's
# post-install step failing must not turn into a reinstall loop. Output in $log.
install_script() {
  local id="$1" url shell installer workdir rc cap
  in_csv "${id}" "${PASEO_HA_TEST_FAIL_INSTALL:-}" && { echo "test seam: ${id} fails" >"${log}"; return 1; }
  url="${PASEO_HA_TEST_SCRIPT_URL:-${SCRIPT_URL[${id}]}}"
  shell="${SCRIPT_SHELL[${id}]}"
  cap="${INSTALL_TIMEOUT}"
  [[ -z "${INSTALL_TIMEOUT_SET}" && -n "${SCRIPT_TIMEOUT[${id}]:-}" ]] && cap="${SCRIPT_TIMEOUT[${id}]}"

  rm -rf "$(provider_bin_dir "${id}")"
  mkdir -p "$(provider_bin_dir "${id}")"

  installer="$(mktemp)"
  # curl's own options: one retry on a transient error, 30 s to connect and 110 s
  # in all, inside the outer 120 s cap. (npm's --fetch-retries/--fetch-timeout are
  # not curl options; curl rejected them, so no installer was ever downloaded.)
  if [[ -f "${url}" ]]; then                    # test seam: a local stub installer
    cp "${url}" "${installer}"
  elif ! timeout -k 5 120 curl -fsSL --retry 1 --connect-timeout 30 --max-time 110 \
         -o "${installer}" "${url}" 2>>"${log}"; then
    echo "could not download the installer from ${url}" >>"${log}"
    rm -f "${installer}"
    return 1
  fi

  # Run it in a scratch directory: some installers (goose) download their archive
  # into the current directory, which would leave a partial download behind on a
  # failure.
  workdir="$(mktemp -d)"
  # shellcheck disable=SC2086  # args is a space-separated list from SCRIPT_ARGS
  (cd "${workdir}" && env ${SCRIPT_ENV[${id}]:-} timeout -k 10 "${cap}" "${shell}" "${installer}" ${SCRIPT_ARGS[${id}]:-}) >"${log}" 2>&1
  rc=$?
  rm -rf "${installer}" "${workdir}"

  if provider_version "${id}" >>"${log}" 2>&1; then
    [[ ${rc} -eq 0 ]] || echo "the installer exited with ${rc}, but ${PROVIDER_BIN[${id}]} runs" >>"${log}"
    return 0
  fi
  [[ ${rc} -eq 0 ]] || echo "the installer exited with ${rc}" >>"${log}"
  return 1
}

log_tail() { grep -v '^[[:space:]]*$' "${log}" | tail -n 5 | while IFS= read -r line; do ph_log_error "  ${line}"; done; }

# --- Uninstall providers that are installed (per stamp) but no longer selected.
# A provider whose uninstall fails stays in the stamp so the next start retries it.
declare -A NEW_STAMP=() NEW_BAD=() NEW_VERSION=()
for id in "${!STAMPED[@]}"; do
  [[ -n "${SELECTED[${id}]:-}" ]] && continue
  ph_log_info "Removing provider ${id}"
  if ! provider_uninstall "${id}" "${STAMPED[${id}]}"; then
    ph_log_warn "Failed to uninstall provider ${id}; it will be retried on the next start"
    NEW_STAMP["${id}"]="${STAMPED[${id}]}"
  fi
done
# A script provider's directory without a stamp is left from an install that was
# interrupted before the stamp was written (the container stopped mid-install).
# Nothing else creates these directories, so a deselected one is removed too.
for id in "${ALL_PROVIDERS[@]}"; do
  provider_is_script "${id}" || continue
  [[ -n "${SELECTED[${id}]:-}" || -n "${STAMPED[${id}]:-}" ]] && continue
  [[ -e "$(provider_bin_dir "${id}")" ]] || continue
  ph_log_info "Removing the unfinished install of provider ${id}"
  rm -rf "$(provider_bin_dir "${id}")" || ph_log_warn "Failed to remove $(provider_bin_dir "${id}"); it will be retried on the next start"
done

# --- Bring each selected provider to its resolved version. A script provider is
# installed once into its own directory and updates itself afterwards, so its
# stamp carries whatever version its CLI reports; an npm provider is compared
# with the latest stable release of its packages on every start.
skipped_checks=""
for id in "${ALL_PROVIDERS[@]}"; do
  [[ -n "${SELECTED[${id}]:-}" ]] || continue
  old="${STAMPED[${id}]:-}"

  if ! provider_arch_ok "${id}"; then
    ph_log_warn "Provider ${id} has no build for ${ARCH} that runs on this image (only for ${PROVIDER_ARCHES[${id}]}); it is not downloaded and stays disabled"
    # Nothing of it can run here: drop any directory left from another machine.
    provider_is_script "${id}" && rm -rf "$(provider_bin_dir "${id}")"
    continue
  fi

  if provider_is_script "${id}"; then
    # The daemon (and agents) find the CLI through PATH; the directory only exists
    # while the provider is selected.
    ph_env_prepend_path "$(provider_cli_dir "${id}")"
    if provider_runs "${id}"; then
      version_seen="$(provider_version "${id}")"
      NEW_STAMP["${id}"]="${PROVIDER_BIN[${id}]}@${version_seen}"
      NEW_VERSION["${id}"]="${version_seen}"
      continue
    fi
    ph_log_info "Installing provider ${id} from ${SCRIPT_URL[${id}]} into $(provider_bin_dir "${id}")..."
    log="$(mktemp)"
    if install_script "${id}"; then
      version_seen="$(provider_version "${id}")"
      ph_log_info "Installed provider ${id}: ${version_seen}"
      NEW_STAMP["${id}"]="${PROVIDER_BIN[${id}]}@${version_seen}"
      NEW_VERSION["${id}"]="${version_seen}"
    else
      ph_log_error "Provider ${id} could not be installed or does not run on $(uname -m) (it will be disabled and retried on the next start). Last output:"
      log_tail
      # A half install is not worth keeping: the next start empties the directory
      # anyway, and this way a failed 336 MB download does not sit in /data.
      rm -rf "$(provider_bin_dir "${id}")"
    fi
    rm -f "${log}"
    continue
  fi

  desired="" lookup_ok=true
  for name in ${PROVIDER_PKGS[${id}]}; do
    if spec="$(resolve_pkg "${name}")"; then desired+="${spec} "; else lookup_ok=false; fi
  done
  desired="${desired% }"

  if [[ "${lookup_ok}" != true ]]; then
    skipped_checks+="${id} "
    [[ -n "${BAD[${id}]:-}" ]] && NEW_BAD["${id}"]="${BAD[${id}]}"
    if [[ -n "${old}" ]] && provider_runs "${id}"; then
      ph_log_warn "Could not check for a newer ${id}; keeping the installed version"
      NEW_STAMP["${id}"]="${old}"
    else
      ph_log_error "Provider ${id} is not installed and the npm registry could not be reached; it stays disabled and will be retried on the next start"
    fi
    continue
  fi

  # Package names dropped from a provider (a maintainer change) are removed.
  for spec in ${old}; do
    name="$(npm_pkg_name "${spec}")"
    [[ " ${desired} " == *" ${name}@"* ]] || npm_uninstall "${spec}" || true
  done

  if [[ "${desired}" == "${old}" ]] && provider_runs "${id}"; then
    NEW_STAMP["${id}"]="${old}"
    continue
  fi
  if [[ "${desired}" == "${BAD[${id}]:-}" && -n "${old}" ]] && provider_runs "${id}"; then
    ph_log_info "Skipping ${id} ${desired}: it failed its check before; keeping ${old}"
    NEW_STAMP["${id}"]="${old}"
    NEW_BAD["${id}"]="${desired}"
    continue
  fi

  ph_log_info "Installing provider ${id} (${desired}) into ${AGENTS_DIR}..."
  log="$(mktemp)"
  if install_specs "${id}" "${desired}"; then
    ph_log_info "Installed provider ${id}: $(provider_version "${id}")"
    NEW_STAMP["${id}"]="${desired}"
  elif [[ -n "${old}" && "${old}" != "${desired}" ]]; then
    ph_log_error "Provider ${id} ${desired} could not be installed or does not run on $(uname -m); rolling back to ${old}. Last output:"
    log_tail
    if install_specs "${id}" "${old}"; then
      ph_log_info "Rolled back provider ${id} to ${old}; ${desired} will not be tried again"
      NEW_STAMP["${id}"]="${old}"
      NEW_BAD["${id}"]="${desired}"
    else
      ph_log_error "Rollback of provider ${id} failed too (it will be disabled and retried on the next start). Last output:"
      log_tail
      # shellcheck disable=SC2086
      npm_uninstall ${desired} || true
    fi
  else
    ph_log_error "Provider ${id} could not be installed or does not run on $(uname -m) (it will be disabled and retried on the next start). Last output:"
    log_tail
    # shellcheck disable=SC2086
    npm_uninstall ${desired} || true
  fi
  rm -f "${log}"
done

write_records() { # write_records <file> <array name>
  local -n from="$2"
  local id out=""
  for id in "${ALL_PROVIDERS[@]}"; do
    [[ -n "${from[${id}]:-}" ]] && out+="${id}=${from[${id}]}"$'\n'
  done
  printf '%s' "${out%$'\n'}" > "$1"
}
write_records "${STAMP}" NEW_STAMP
write_records "${FAILED}" NEW_BAD

# --- Sync Paseo's provider enable flags (the add-on owns these on every start).
# Paseo's `config set` only accepts the whole agents.providers object (dynamic keys
# have no per-field path), so read it, merge the enabled flags with jq (keeping
# any other overrides under agents.providers.<id>) and write it back in one call.
enabled_list=""
summary=""
flags='{}'
for id in "${ALL_PROVIDERS[@]}"; do
  state=false
  if [[ -n "${SELECTED[${id}]:-}" ]] && provider_runs "${id}"; then
    state=true
    enabled_list+="${id} "
    version="${NEW_VERSION[${id}]:-}"
    if [[ -z "${version}" ]]; then
      # npm provider: the stamp is `<specs>` and its last spec ends in @<version>.
      main="${NEW_STAMP[${id}]:-?}"
      main="${main##* }"
      version="${main##*@}"
    fi
    summary+="${id} ${version}, "
  elif [[ -n "${SELECTED[${id}]:-}" ]]; then
    ph_log_warn "Provider ${id} is selected but its CLI is not usable; disabling it in Paseo"
  fi
  flags="$(jq -c --arg id "${id}" --argjson s "${state}" '.[$id] = {enabled: $s}' <<<"${flags}")"
done
summary="${summary%, }"
[[ -n "${skipped_checks}" ]] && summary+=" (update check skipped for ${skipped_checks% }: npm registry unreachable)"
ph_log_info "Providers: ${summary:-none}"

# A failed or unreadable read must not look like "no overrides": writing the whole object
# back would then erase the user's other provider settings. `config get` succeeds with
# set:false when nothing is stored, which is the only case that means an empty object.
merged=""
if raw="$(paseo daemon config get agents.providers --home "${PASEO_HOME}" --json 2>/dev/null)" \
   && existing="$(jq -ce 'if .set == true then (.value | select(type == "object")) elif .set == false then {} else empty end' <<<"${raw}" 2>/dev/null)" \
   && [[ -n "${existing}" ]]; then
  merged="$(jq -cn --argjson e "${existing}" --argjson f "${flags}" '$e * $f' 2>/dev/null)"
fi
if [[ -z "${merged}" ]]; then
  ph_log_warn "Could not read Paseo's provider settings; leaving them unchanged (the enable flags were not synced)"
elif paseo daemon config set agents.providers "${merged}" --home "${PASEO_HOME}" >/dev/null 2>&1; then
  ph_log_info "Paseo providers enabled: ${enabled_list:-none}"
else
  ph_log_warn "Failed to set Paseo provider enable flags; Paseo keeps its previous provider settings"
fi
exit 0
