#!/command/with-contenv bashio
# shellcheck shell=bash
# ==============================================================================
# init-paseo: read add-on options, prepare persistent dirs and the daemon env,
# then run drop-in hooks from /etc/paseo-ha/init.d (sorted, non-fatal).
# ==============================================================================
set -o pipefail
# shellcheck source=/usr/local/lib/paseo-ha/common.sh
source /usr/local/lib/paseo-ha/common.sh

mkdir -p "${PASEO_HA_RUN_DIR}"
: > "${PASEO_HA_ENV_FILE}"
chmod 600 "${PASEO_HA_ENV_FILE}"

# --- Persistent home layout (D6) ---------------------------------------------
HOME_DIR="${PASEO_HA_DATA}/home"
ph_env_set HOME "${HOME_DIR}"
ph_env_set PASEO_HOME "${HOME_DIR}/.paseo"
ph_env_set CLAUDE_CONFIG_DIR "${HOME_DIR}/.claude"
ph_env_set CODEX_HOME "${HOME_DIR}/.codex"
ph_env_set PI_CODING_AGENT_DIR "${HOME_DIR}/.pi/agent"
ph_env_set XDG_CONFIG_HOME "${HOME_DIR}/.config"
ph_env_set XDG_DATA_HOME "${HOME_DIR}/.local/share"
ph_env_set XDG_STATE_HOME "${HOME_DIR}/.local/state"
ph_env_set XDG_CACHE_HOME "${HOME_DIR}/.cache"
ph_env_set SHELL /bin/bash
ph_env_set TERM xterm-256color
for d in "${HOME}" "${PASEO_HOME}" "${CLAUDE_CONFIG_DIR}" "${CODEX_HOME}" \
         "${PI_CODING_AGENT_DIR}" "${XDG_CONFIG_HOME}" "${XDG_DATA_HOME}" \
         "${XDG_STATE_HOME}" "${XDG_CACHE_HOME}"; do
  mkdir -p "${d}"
done
chmod 700 "${HOME}"

# No daemon can be running yet in this fresh container. A pid lock left in /data by
# the previous container may name a PID that is reused here, which would make
# `paseo daemon run` think another daemon is running and exit at once.
rm -f "${PASEO_HOME}/paseo.pid"

# Persistently installed agent CLIs (group 4) come first on PATH.
mkdir -p "${PASEO_HA_DATA}/agents"
ph_env_prepend_path "${PASEO_HA_DATA}/agents/node_modules/.bin"

# --- Workspace -----------------------------------------------------------------
WORKSPACE="$(ph_opt .workspace /homeassistant)"
if ! mkdir -p "${WORKSPACE}" 2>/dev/null; then
  ph_log_warn "Cannot create workspace ${WORKSPACE}; falling back to ${HOME}"
  WORKSPACE="${HOME}"
fi
ph_env_set PASEO_HA_WORKSPACE "${WORKSPACE}"

# --- Direct port (group 6, design D4) ------------------------------------------
# The daemon stays loopback-only unless the user mapped port 6767 AND set a
# password. With both, the daemon listens on 0.0.0.0 for the Paseo apps/CLI and
# nginx authenticates upstream (see 50-nginx.sh) so ingress stays password-free.
PASSWORD="$(ph_opt .password)"
# A password of only whitespace is no password. Paseo 0.21.2 and later refuse to
# start with such a PASEO_PASSWORD, and older releases ran the direct port without
# one. Checked with JavaScript's trim(), the daemon's own definition of whitespace
# (it also covers U+00A0 and U+FEFF, which bash's [[:space:]] does not). The value
# goes through the environment, never the command line.
if [[ -n "${PASSWORD}" ]] && PH_PASSWORD="${PASSWORD}" node -e 'process.exit(process.env.PH_PASSWORD.trim() === "" ? 0 : 1)'; then
  ph_log_warn "The password option contains only whitespace; it is treated as empty"
  PASSWORD=""
fi
DIRECT_PORT=""
if bashio::addon.available 2>/dev/null; then
  DIRECT_PORT="$(bashio::addon.port '6767' 2>/dev/null || true)"
else
  DIRECT_PORT="${PASEO_HA_DIRECT_PORT:-}"   # test seam for non-Supervisor environments
fi

# --- Fixed Paseo settings (D7a: add-on owned) ----------------------------------
ph_env_set PASEO_WEB_UI_ENABLED true
ph_env_set PASEO_LISTEN "127.0.0.1:${PASEO_HA_DAEMON_PORT}"
ph_env_set PASEO_TRUSTED_PROXIES loopback
ph_env_set PASEO_LOG_CONSOLE_FORMAT pretty

if [[ -n "${PASSWORD}" ]]; then
  if [[ -n "${DIRECT_PORT}" ]]; then
    ph_env_set PASEO_LISTEN "0.0.0.0:${PASEO_HA_DAEMON_PORT}"
    ph_env_set PASEO_PASSWORD "${PASSWORD}"
    ph_log_info "Direct port ${PASEO_HA_DAEMON_PORT} enabled with password (host port ${DIRECT_PORT})"
  else
    ph_log_warn "A password is set but port ${PASEO_HA_DAEMON_PORT} is not mapped; the daemon stays loopback-only and the direct port stays disabled"
  fi
elif [[ -n "${DIRECT_PORT}" ]]; then
  ph_log_warn "Port ${PASEO_HA_DAEMON_PORT} is mapped but no password is set; the daemon stays loopback-only, so the direct port refuses outside connections"
fi

# The add-on's `password` option is the only daemon password. Paseo can also store
# one in its own config.json (Settings > Devices since Paseo 0.20, or
# `paseo daemon set-password`); that one applies to every connection, including the
# sidebar, where nginx only authenticates with the add-on's password, so the sidebar
# would ask for it. Remove it on every start: the sidebar never asks for a password
# and a restart always gets the user back in. No daemon runs yet, so this only edits
# the file. PASEO_PASSWORD is dropped for these calls so they see the stored value.
if stored="$(env -u PASEO_PASSWORD paseo daemon config get daemon.auth.password --home "${PASEO_HOME}" --json 2>/dev/null)" \
   && [[ "$(jq -r '.set' <<<"${stored}" 2>/dev/null)" == true ]]; then
  if env -u PASEO_PASSWORD paseo daemon set-password --remove --home "${PASEO_HOME}" --json >/dev/null 2>&1; then
    ph_log_warn "Removed the daemon password set in the Paseo app: it would make the sidebar ask for it. Use the add-on's password option (with port ${PASEO_HA_DAEMON_PORT} mapped) to protect direct access."
  else
    ph_log_warn "Could not remove the daemon password set in the Paseo app; the sidebar may ask for it"
  fi
fi

# Paseo 0.23 adds access control (Settings > Access in the app, `paseo access enable`):
# when it is on, every connection except the local CLI needs an invite or the daemon
# password. The sidebar reaches the daemon through nginx without an invite, and with the
# password only when the add-on's password is in use, so devices that were never invited
# (or a browser whose storage was cleared) would be locked out of the sidebar. Turn it
# off on every start, like the password above. No daemon runs yet, so `paseo access`
# edits Paseo's database directly. Without the database nothing can have turned it on.
if [[ -f "${PASEO_HOME}/paseo.db" ]]; then
  access_err="$(mktemp)"
  if ! access="$(env -u PASEO_PASSWORD paseo access status --home "${PASEO_HOME}" --json 2>"${access_err}")" \
     || ! access_mode="$(jq -er '.mode' <<<"${access}" 2>/dev/null)"; then
    # With --json the CLI reports errors as JSON on stderr; fall back to the last line.
    access_why="$(jq -r '.error.message // empty' "${access_err}" 2>/dev/null || true)"
    [[ -n "${access_why}" ]] || access_why="$(tail -n 1 "${access_err}")"
    ph_log_warn "Could not read Paseo's access control setting (${access_why:-unexpected output}); if it is on, the sidebar may ask for an invite"
  elif [[ "${access_mode}" != open ]]; then
    if env -u PASEO_PASSWORD paseo access disable --home "${PASEO_HOME}" >/dev/null 2>&1; then
      ph_log_warn "Turned off access control set in the Paseo app: it would make the sidebar ask for an invite. Home Assistant controls who can open the sidebar; use the add-on's password option (with port ${PASEO_HA_DAEMON_PORT} mapped) to protect direct access."
    else
      ph_log_warn "Could not turn off access control set in the Paseo app; the sidebar may ask for an invite"
    fi
  fi
  rm -f "${access_err}"
fi

LOG_LEVEL="$(ph_opt .log_level info)"
ph_env_set PASEO_LOG_CONSOLE_LEVEL "${LOG_LEVEL}"

# --- Speech (defaults off) -----------------------------------------------------
DICTATION="$(ph_opt_bool dictation)"; DICTATION="${DICTATION:-false}"
VOICE="$(ph_opt_bool voice_mode)"; VOICE="${VOICE:-false}"
SPEECH_PROVIDER="$(ph_opt .speech_provider local)"
ph_env_set PASEO_DICTATION_ENABLED "${DICTATION}"
ph_env_set PASEO_VOICE_MODE_ENABLED "${VOICE}"
ph_env_set PASEO_DICTATION_STT_PROVIDER "${SPEECH_PROVIDER}"
ph_env_set PASEO_VOICE_STT_PROVIDER "${SPEECH_PROVIDER}"
ph_env_set PASEO_VOICE_TTS_PROVIDER "${SPEECH_PROVIDER}"
if [[ "${SPEECH_PROVIDER}" == "local" ]] && { [[ "${DICTATION}" == "true" ]] || [[ "${VOICE}" == "true" ]]; }; then
  if ! paseo-ha-speech-check >/dev/null 2>&1; then
    # Turn both features off: otherwise the daemon would still download ~0.6-1 GB of
    # models that the engine cannot load. Later ph_env_set calls override the ones above.
    ph_env_set PASEO_DICTATION_ENABLED false
    ph_env_set PASEO_VOICE_MODE_ENABLED false
    ph_log_warn "Local speech engine (sherpa-onnx-node) cannot load on this platform ($(uname -m)). Dictation and voice mode are turned off and no speech models are downloaded; set speech_provider to 'openai' and add OPENAI_API_KEY to env_vars instead."
  else
    ph_log_info "Local speech enabled: models (~0.6-1 GB) are downloaded once into ${PASEO_HOME}/models/local-speech"
  fi
fi

# --- Hostnames -----------------------------------------------------------------
HOSTNAMES="$(ph_opt_list hostnames | paste -sd, -)"
if [[ -n "${HOSTNAMES}" ]]; then
  ph_env_set PASEO_HOSTNAMES "${HOSTNAMES}"
fi

# --- Relay: unset -> Paseo UI owns it; set -> forced -----------------------------
RELAY="$(ph_opt_bool relay)"
if [[ -n "${RELAY}" ]]; then
  ph_env_set PASEO_RELAY_ENABLED "${RELAY}"
  ph_log_info "Relay forced ${RELAY} by add-on option"
fi

# --- Worktrees root (persisted Paseo config; no env var exists) ----------------
WORKTREES_ROOT="$(ph_opt .worktrees_root)"
if [[ -n "${WORKTREES_ROOT}" ]]; then
  mkdir -p "${WORKTREES_ROOT}" || ph_log_warn "Cannot create worktrees root ${WORKTREES_ROOT}"
  paseo daemon config set worktrees.root "${WORKTREES_ROOT}" --home "${PASEO_HOME}" >/dev/null 2>&1 \
    || ph_log_warn "Failed to set worktrees.root"
else
  paseo daemon config unset worktrees.root --home "${PASEO_HOME}" >/dev/null 2>&1 || true
fi

# --- User environment variables (names only are logged) ------------------------
while IFS= read -r entry; do
  [[ -z "${entry}" ]] && continue
  name="$(jq -r '.name // empty' <<<"${entry}")"
  value="$(jq -r '.value // ""' <<<"${entry}")"
  if [[ ! "${name}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
    ph_log_warn "Skipping env_vars entry with an invalid name"
    continue
  fi
  ph_env_set "${name}" "${value}"
  ph_log_info "Exported environment variable ${name}"
done < <(jq -c '(.env_vars // [])[]' "${PASEO_HA_OPTIONS_FILE}" 2>/dev/null)

# --- OpenAI text-to-speech (Paseo 0.23+) ----------------------------------------
# OpenAI retired its hosted text-to-speech, so with the openai provider Paseo 0.23+
# offers voice mode (which speaks its replies) only with an OpenAI-compatible server:
# a server URL saved in the app's voice settings, else OPENAI_TTS_BASE_URL, else
# OPENAI_BASE_URL (the same order as Paseo; a saved URL wins over env_vars). Warn when
# the URL that wins cannot speak: none, api.openai.com, or not an http(s) URL (judged
# like Paseo). Dictation is not affected. The check exits 0 when the URL can speak,
# 2 when an unusable URL saved in the app wins, 1 otherwise.
if [[ "${VOICE}" == true && "${SPEECH_PROVIDER}" == openai ]]; then
  saved_tts="$(paseo daemon config get features.voiceMode.tts --home "${PASEO_HOME}" --json 2>/dev/null || true)"
  tts_check=0
  PH_SAVED_TTS="${saved_tts}" node -e '
    const pick = (...values) => values.map((v) => (typeof v === "string" ? v.trim() : "")).find(Boolean);
    let saved;
    try { saved = JSON.parse(process.env.PH_SAVED_TTS || "{}").value; } catch { saved = undefined; }
    const savedUrl = pick(saved && saved.provider === "openai" ? saved.baseUrl : undefined);
    const url = savedUrl ?? pick(process.env.OPENAI_TTS_BASE_URL, process.env.OPENAI_BASE_URL);
    let host = "";
    try {
      const parsed = new URL(url);
      if (parsed.protocol === "http:" || parsed.protocol === "https:") host = parsed.hostname.toLowerCase();
    } catch { host = ""; }
    if (host !== "" && host !== "api.openai.com") process.exit(0);
    process.exit(savedUrl !== undefined ? 2 : 1);
  ' 2>/dev/null || tts_check=$?
  if [[ "${tts_check}" == 2 ]]; then
    ph_log_warn "Voice mode is unavailable: OpenAI retired its hosted text-to-speech, and the speech server saved in Paseo's voice settings is not an OpenAI-compatible server (it is used instead of env_vars). Replace or clear it there. Dictation keeps working with OPENAI_API_KEY."
  elif [[ "${tts_check}" != 0 ]]; then
    ph_log_warn "Voice mode is unavailable: OpenAI retired its hosted text-to-speech, so Paseo needs an OpenAI-compatible speech server to speak replies. Add OPENAI_TTS_BASE_URL (the server's URL) and OPENAI_TTS_API_KEY (its key, any value if it needs none) to env_vars, or set the server in Paseo's voice settings. Dictation keeps working with OPENAI_API_KEY."
  fi
fi

# --- Drop-in hooks ---------------------------------------------------------------
# Each hook runs in its own bash process with common.sh sourced and the daemon env
# so far loaded. Hooks call ph_env_set to add daemon variables. Failures are
# logged and never abort startup.
shopt -s nullglob
for hook in "${PASEO_HA_HOOK_DIR}"/*.sh; do
  ph_log_debug "Running init hook $(basename "${hook}")"
  if ! bash -c 'source /usr/local/lib/paseo-ha/common.sh; ph_load_env; source "$1"' _ "${hook}"; then
    ph_log_warn "Init hook $(basename "${hook}") failed (continuing)"
  fi
done

ph_log_info "Paseo ${PASEO_HA_PASEO_VERSION:-?}; workspace ${WORKSPACE}"
exit 0
