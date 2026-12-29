#!/usr/bin/env bash
# ==============================================================================
# Direct-port test (tasks 6.1 / 6.2). Runs the image twice with a fake
# /data/options.json and PASEO_HA_DIRECT_PORT=6767 (the test seam standing in for
# bashio::addon.port):
#
#   Case A: password set
#     - add-on log reports the direct port enabled; no password in the log
#     - from another container: /api/health on :6767 without a bearer -> 401
#     - ... with the right bearer -> 200, with a wrong bearer -> 401
#     - ingress (:8099, from 172.30.32.2) still works with no prompt -> 200
#     - the WebSocket through ingress reaches the daemon (101); the answer names no
#       subprotocol and does not contain the password; a browser-like client opens it
#     - Paseo's CLI: through ingress admitted without a password; on :6767 refused
#       with a wrong password and admitted with the right one
#   Case B: no password
#     - add-on log has the "no password" warning
#     - :6767 from another container refuses the connection
#   Case C: no add-on password, but a daemon password stored in Paseo's own
#           config.json (set in the Paseo app or with `paseo daemon set-password`)
#     - the add-on removes it on start and logs a warning (no hash in the log)
#     - a password-protected route through ingress answers 200, not 401
#   Case D: a password of only whitespace (spaces and U+00A0)
#     - treated as no password: warning logged, the daemon starts (Paseo 0.21.2+
#       refuses a blank PASEO_PASSWORD) and stays loopback-only
#     - ingress still works
#   Case E: no add-on password, but access control turned on in Paseo (0.23+,
#           Settings > Access or `paseo access enable`)
#     - before the restart the ingress gets 401 on /api/status (the lockout)
#     - after a restart the add-on has turned it off, logged a warning, and a
#       protected route through ingress answers 200
#
# Usage: run.sh <image>
# Env:   DP_TIMEOUT  seconds to wait for health (default 180)
# ==============================================================================
set -euo pipefail
export MSYS_NO_PATHCONV=1

IMAGE="${1:-}"
[[ -n "${IMAGE}" ]] || { echo "usage: $0 <image>" >&2; exit 2; }

TIMEOUT="${DP_TIMEOUT:-180}"
NET=paseo-dp-net
ADDON=paseo-dp-addon
INGRESS=paseo-dp-ingress   # 172.30.32.2 = HA ingress proxy
OTHER=paseo-dp-other       # a LAN client
SUBNET=172.30.32.0/23
ADDON_IP=172.30.33.10
INGRESS_PATH=/api/hassio_ingress/dptest
PASSWORD='s3cret-pw'
# bcrypt hash (cost 4) of 'app-set-pw', as Paseo stores a password set in the app.
APP_PASSWORD_HASH='$2b$04$7AXljIn2dqhxMcqqhVyMWeM7Nk5bsLF6H/b9D4.GpqfFOP6s0buJq'
FAILED=0
WORK="$(mktemp -d)"

log()  { echo "[direct-port] $*"; }
pass() { echo "[direct-port] PASS: $*"; }
fail() { echo "[direct-port] FAIL: $*" >&2; FAILED=1; }

cleanup() {
  docker rm -f "${ADDON}" "${INGRESS}" "${OTHER}" >/dev/null 2>&1 || true
  docker network rm "${NET}" >/dev/null 2>&1 || true
  rm -rf "${WORK}"
}
trap '[[ "${FAILED}" -ne 0 ]] && docker logs "${ADDON}" 2>&1 | tail -40 >&2; cleanup' EXIT

ccurl() { local c="$1"; shift; docker exec "${c}" curl -sS --max-time 10 "$@"; }

start_addon() { # $1 = password ("" for none), $2 = optional Paseo config.json to seed
  docker rm -f "${ADDON}" >/dev/null 2>&1 || true
  if [[ -n "$1" ]]; then pw=',"password":"'"$1"'"'; else pw=""; fi
  printf '{"workspace":"/homeassistant","git_snapshot":false,"providers":["pi"],"env_vars":[],"hostnames":[],"log_level":"info","dictation":false,"voice_mode":false,"speech_provider":"local"%s}' "${pw}" > "${WORK}/options.json"
  docker create --name "${ADDON}" --network "${NET}" --ip "${ADDON_IP}" \
    -e PASEO_HA_DIRECT_PORT=6767 "${IMAGE}" >/dev/null
  local d="${WORK}/data"; rm -rf "${d}"; mkdir -p "${d}"; cp "${WORK}/options.json" "${d}/options.json"
  if [[ -n "${2:-}" ]]; then mkdir -p "${d}/home/.paseo"; printf '%s' "$2" > "${d}/home/.paseo/config.json"; fi
  local hp="${d}"; command -v cygpath >/dev/null 2>&1 && hp="$(cygpath -m "${d}")"
  docker cp "${hp}" "${ADDON}:/data"
  docker start "${ADDON}" >/dev/null
  wait_addon
}

wait_addon() { # wait until the daemon and nginx answer
  local deadline=$(( $(date +%s) + TIMEOUT ))
  until docker exec "${ADDON}" curl -s -o /dev/null --max-time 3 http://127.0.0.1:6767/api/health 2>/dev/null; do
    [[ "$(docker inspect -f '{{.State.Running}}' "${ADDON}")" == true ]] || { fail "add-on exited"; docker logs "${ADDON}" 2>&1 | tail -50 >&2; exit 1; }
    (( $(date +%s) < deadline )) || { fail "timeout waiting for daemon"; docker logs "${ADDON}" 2>&1 | tail -50 >&2; exit 1; }
    sleep 3
  done
  # nginx starts after the daemon; wait for the ingress listener too.
  until ccurl "${INGRESS}" -o /dev/null -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/health" 2>/dev/null; do
    (( $(date +%s) < deadline )) || { fail "timeout waiting for nginx"; exit 1; }
    sleep 2
  done
}

docker rm -f "${ADDON}" "${INGRESS}" "${OTHER}" >/dev/null 2>&1 || true
docker network rm "${NET}" >/dev/null 2>&1 || true
docker network create --subnet "${SUBNET}" "${NET}" >/dev/null
docker run -d --name "${INGRESS}" --network "${NET}" --ip 172.30.32.2 --entrypoint sleep "${IMAGE}" infinity >/dev/null
docker run -d --name "${OTHER}" --network "${NET}" --ip 172.30.32.99 --entrypoint sleep "${IMAGE}" infinity >/dev/null

# --- Case A: password set ----------------------------------------------------------
log "Case A: password set, port 6767 mapped"
start_addon "${PASSWORD}"
LOGS="$(docker logs "${ADDON}" 2>&1)"
grep -q "Direct port 6767 enabled with password" <<<"${LOGS}" && pass "A) log says the direct port is enabled" \
  || fail "A) no 'Direct port ... enabled' log line"
if grep -qF "${PASSWORD}" <<<"${LOGS}"; then fail "A) password leaked into the add-on log"; else pass "A) password not in the log"; fi

code="$(ccurl "${OTHER}" -o /dev/null -w '%{http_code}' "http://${ADDON_IP}:6767/api/status" || true)"
[[ "${code}" == 401 ]] && pass "A) :6767/api/status without bearer -> 401" || fail "A) without bearer -> ${code} (want 401)"
code="$(ccurl "${OTHER}" -o /dev/null -w '%{http_code}' -H "Authorization: Bearer ${PASSWORD}" "http://${ADDON_IP}:6767/api/status" || true)"
[[ "${code}" == 200 ]] && pass "A) :6767/api/status with bearer -> 200" || fail "A) with bearer -> ${code} (want 200)"
code="$(ccurl "${OTHER}" -o /dev/null -w '%{http_code}' -H "Authorization: Bearer wrong" "http://${ADDON_IP}:6767/api/status" || true)"
[[ "${code}" == 401 ]] && pass "A) wrong bearer -> 401" || fail "A) wrong bearer -> ${code} (want 401)"

code="$(ccurl "${INGRESS}" -o /dev/null -w '%{http_code}' -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/health" || true)"
[[ "${code}" == 200 ]] && pass "A) ingress /api/health without credentials -> 200" || fail "A) ingress -> ${code} (want 200)"
# Retried briefly, as in the smoke test: a just-started 0.11.x daemon answers
# /api/health before its WebSocket listener binds, so the first upgrade after a
# start can get a 503. Once this gets 101 the listener is up, which the
# handshake checks below also rely on.
tries=0
while :; do
  headers="$(docker exec "${INGRESS}" curl -s --http1.1 --max-time 5 -D - -o /dev/null \
    -H "X-Ingress-Path: ${INGRESS_PATH}" -H "Connection: Upgrade" -H "Upgrade: websocket" \
    -H "Sec-WebSocket-Version: 13" -H "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==" \
    "http://${ADDON}:8099/ws" || true)"
  code="$(head -n 1 <<<"${headers}" | awk '{print $2}')"
  if [[ "${code}" == 101 ]]; then break; fi
  tries=$((tries + 1))
  if (( tries >= 10 )); then break; fi
  sleep 1
done
[[ "${code}" == 101 ]] && pass "A) ingress WebSocket upgrade -> 101" || fail "A) ingress WS -> ${code} (want 101)"
# The browser asked for no subprotocol, so the answer must name none: a browser fails
# the handshake on an unrequested one. It must never carry the password either.
if grep -qi '^Sec-WebSocket-Protocol:' <<<"${headers}"; then
  fail "A) the ingress upgrade answer names a subprotocol the browser did not ask for"
else pass "A) the ingress upgrade answer names no subprotocol"; fi
if grep -qF "${PASSWORD}" <<<"${headers}"; then fail "A) the password is in the ingress upgrade answer"
else pass "A) the password is not in the ingress upgrade answer"; fi
# A spec-compliant WebSocket client (Node's, which follows the browser rules) through ingress.
if out="$(docker exec "${INGRESS}" node -e '
  const ws = new WebSocket(process.argv[1]);
  const timer = setTimeout(() => { console.log("timeout"); process.exit(1); }, 10000);
  ws.onopen = () => { clearTimeout(timer); ws.close(); process.exit(0); };
  ws.onclose = (e) => { clearTimeout(timer); console.log("closed " + e.code); process.exit(1); };
' "ws://${ADDON}:8099/ws" 2>&1)"; then pass "A) a browser-like WebSocket through ingress opens"
else fail "A) a browser-like WebSocket through ingress did not open: ${out}"; fi
# The daemon checks the password of a WebSocket only when the client sends its hello
# (Paseo 0.23+; before, right after the upgrade), so a bare upgrade proves nothing about
# it. Paseo's own CLI does the full handshake (PASEO_PASSWORD is its password):
# - through ingress with no password: nginx adds the bearer, so the CLI gets in;
# - directly with a wrong password: refused; with the right one: admitted.
pcli() { # pcli <container> <password, "" for none> <host:port>
  docker exec -e "PASEO_PASSWORD=$2" "$1" sh -c 'cd /tmp && HOME=/tmp/cli-home paseo ls --host "$0" -q' "$3" 2>&1
}
if out="$(pcli "${INGRESS}" "" "${ADDON}:8099")"; then
  pass "A) Paseo CLI through ingress without a password is admitted (bearer added by nginx)"
else fail "A) Paseo CLI through ingress without a password failed: $(tail -n 2 <<<"${out}")"; fi
if out="$(pcli "${OTHER}" wrong "${ADDON_IP}:6767")"; then
  fail "A) Paseo CLI on :6767 with a wrong password was admitted"
elif grep -q "rejected the password" <<<"${out}"; then pass "A) Paseo CLI on :6767 with a wrong password is refused"
else fail "A) Paseo CLI on :6767 with a wrong password failed for another reason: $(tail -n 2 <<<"${out}")"; fi
if grep -q "Refused a daemon password" <<<"$(docker logs "${ADDON}" 2>&1)"; then pass "A) the daemon logged the refused password"
else fail "A) the daemon did not log 'Refused a daemon password'"; fi
if out="$(pcli "${OTHER}" "${PASSWORD}" "${ADDON_IP}:6767")"; then
  pass "A) Paseo CLI on :6767 with the right password is admitted"
else fail "A) Paseo CLI on :6767 with the right password failed: $(tail -n 2 <<<"${out}")"; fi

# --- Case B: no password -----------------------------------------------------------
log "Case B: no password, port 6767 mapped"
start_addon ""
LOGS="$(docker logs "${ADDON}" 2>&1)"
grep -q "mapped but no password is set" <<<"${LOGS}" && pass "B) warning logged" || fail "B) no 'mapped but no password' warning"
if docker exec "${OTHER}" curl -s --max-time 5 -o /dev/null "http://${ADDON_IP}:6767/api/health"; then
  fail "B) :6767 reachable from another host without a password"
else pass "B) :6767 refuses connections from another host"; fi
code="$(ccurl "${INGRESS}" -o /dev/null -w '%{http_code}' -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/health" || true)"
[[ "${code}" == 200 ]] && pass "B) ingress still works -> 200" || fail "B) ingress -> ${code}"

# --- Case C: a daemon password stored by the Paseo app -----------------------------
log "Case C: no add-on password, daemon password stored in Paseo's config.json"
start_addon "" '{"daemon":{"auth":{"password":"'"${APP_PASSWORD_HASH}"'"}}}'
LOGS="$(docker logs "${ADDON}" 2>&1)"
grep -q "Removed the daemon password set in the Paseo app" <<<"${LOGS}" && pass "C) stored password removed, warning logged" \
  || fail "C) no 'Removed the daemon password' warning"
if grep -qF "${APP_PASSWORD_HASH}" <<<"${LOGS}"; then fail "C) password hash leaked into the add-on log"; else pass "C) password hash not in the log"; fi
if docker exec "${ADDON}" grep -qF "${APP_PASSWORD_HASH}" /data/home/.paseo/config.json; then
  fail "C) the password hash is still in config.json"
else pass "C) config.json no longer holds the password"; fi
# /api/status needs the daemon password when one is set (/api/health never does).
code="$(ccurl "${INGRESS}" -o /dev/null -w '%{http_code}' -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/status" || true)"
[[ "${code}" == 200 ]] && pass "C) ingress /api/status without credentials -> 200" || fail "C) ingress /api/status -> ${code} (want 200)"

# --- Case D: a password of only whitespace ----------------------------------------
# Spaces and a no-break space (U+00A0, UTF-8 c2 a0): Paseo's trim() counts both as
# whitespace; bash's [[:space:]] may not count U+00A0, depending on the locale.
log "Case D: password of only whitespace, port 6767 mapped"
start_addon $' \xc2\xa0 '
LOGS="$(docker logs "${ADDON}" 2>&1)"
if grep -q "password option contains only whitespace" <<<"${LOGS}"; then pass "D) blank password warning logged"
else fail "D) no 'password option contains only whitespace' warning"; fi
if grep -q "mapped but no password is set" <<<"${LOGS}"; then pass "D) treated as no password"
else fail "D) no 'mapped but no password' warning"; fi
if grep -q "PASEO_PASSWORD contains only whitespace" <<<"${LOGS}"; then
  fail "D) the daemon got a blank PASEO_PASSWORD"
else pass "D) the daemon did not get a blank PASEO_PASSWORD"; fi
if docker exec "${OTHER}" curl -s --max-time 5 -o /dev/null "http://${ADDON_IP}:6767/api/status"; then
  fail "D) :6767 reachable from another host with a blank password"
else pass "D) :6767 refuses connections from another host"; fi
code="$(ccurl "${INGRESS}" -o /dev/null -w '%{http_code}' -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/status" || true)"
if [[ "${code}" == 200 ]]; then pass "D) ingress /api/status -> 200"
else fail "D) ingress /api/status -> ${code} (want 200)"; fi

# --- Case E: access control turned on in the Paseo app -----------------------------
# Paseo 0.23+: with access control on, a connection that is not the local CLI needs an
# invite or the daemon password, so the sidebar (no invite, no password here) gets 401
# on /api/status. Turned on live with the CLI (as the app does), then the add-on restarts.
log "Case E: no add-on password, access control turned on in Paseo"
start_addon ""
docker exec "${ADDON}" paseo access enable --home /data/home/.paseo >/dev/null 2>&1 \
  || fail "E) could not turn access control on (test setup)"
code="$(ccurl "${INGRESS}" -o /dev/null -w '%{http_code}' -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/status" || true)"
[[ "${code}" == 401 ]] && pass "E) before the restart, ingress /api/status -> 401 (the lockout the add-on prevents)" \
  || fail "E) before the restart, ingress /api/status -> ${code} (want 401: access control did not take effect)"
docker restart "${ADDON}" >/dev/null
wait_addon
LOGS="$(docker logs "${ADDON}" 2>&1)"
grep -q "Turned off access control set in the Paseo app" <<<"${LOGS}" && pass "E) access control turned off, warning logged" \
  || fail "E) no 'Turned off access control' warning"
mode="$(docker exec "${ADDON}" sh -c 'paseo access status --home /data/home/.paseo --json 2>/dev/null | jq -r .mode' 2>/dev/null || true)"
[[ "${mode}" == open ]] && pass "E) access control is off after the restart" || fail "E) access control mode is '${mode}' (want open)"
code="$(ccurl "${INGRESS}" -o /dev/null -w '%{http_code}' -H "X-Ingress-Path: ${INGRESS_PATH}" "http://${ADDON}:8099/api/status" || true)"
[[ "${code}" == 200 ]] && pass "E) ingress /api/status without credentials -> 200" || fail "E) ingress /api/status -> ${code} (want 200)"

[[ "${FAILED}" -eq 0 ]] || { log "Direct-port test FAILED"; exit 1; }
log "Direct-port test passed"
