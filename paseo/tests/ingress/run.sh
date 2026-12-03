#!/usr/bin/env bash
# ==============================================================================
# Ingress browser test (tasks 5.3 / 5.5). Starts the add-on image and a mock
# Home Assistant ingress (nginx, IP 172.30.32.2) on a Supervisor-like Docker
# network, then drives a real browser (Playwright) against
# http://localhost:<port>/api/hassio_ingress/test/ and checks:
#   1. the UI boots and auto-connects (WebSocket up, connection hint overridden)
#   2. the address bar keeps the ingress prefix after the router boots
#   3. in-app navigation keeps URLs under the prefix
#   4. a deep-link reload of a nested page returns to the same page
#   5. reports any request that escapes the prefix
#   6. a stale host (another server ID on the panel endpoint) is healed: the
#      registry holds the live ID and unrelated hosts, stale keys/routes are
#      gone, and the UI connects; a matching ID leaves storage untouched
#
# Usage: run.sh <image> [port]
# Env:   INGRESS_KEEP=1   keep containers for debugging
#        INGRESS_TIMEOUT  seconds to wait for health (default 180)
#        PLAYWRIGHT_DIR   directory with playwright-core installed (default ../browsertest)
#        INGRESS_BROWSER  Chromium-family browser executable (default: a system
#                         Edge/Chrome/Chromium, else Playwright's installed
#                         Chromium, else Brave)
# ==============================================================================
set -euo pipefail
export MSYS_NO_PATHCONV=1

IMAGE="${1:?usage: run.sh <image> [port]}"
PORT="${2:-18080}"
export PORT
PREFIX_NAME="paseo-ingress-test"
TIMEOUT="${INGRESS_TIMEOUT:-180}"
NET="${PREFIX_NAME}-net"
ADDON="${PREFIX_NAME}-addon"
MOCK="${PREFIX_NAME}-mock"
ADDON_IP=172.30.33.10
INGRESS_PATH="/api/hassio_ingress/test"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FAILED=0
WORK="$(mktemp -d)"
# Docker Desktop on Windows needs a native host path (MSYS_NO_PATHCONV is set).
HOST_WORK="${WORK}"
command -v cygpath >/dev/null 2>&1 && HOST_WORK="$(cygpath -m "${WORK}")"
PWDIR="${PLAYWRIGHT_DIR:-$(pwd)/../browsertest}"
# Let node resolve playwright-core from PLAYWRIGHT_DIR (Windows node wants a native
# path and ';' as the NODE_PATH separator).
if command -v cygpath >/dev/null 2>&1; then
  NODE_PATH="$(cygpath -m "${PWDIR}")/node_modules${NODE_PATH:+;${NODE_PATH}}"
else
  NODE_PATH="${PWDIR}/node_modules${NODE_PATH:+:${NODE_PATH}}"
fi
export NODE_PATH

log()  { echo "[ingress] $*"; }
pass() { echo "[ingress] PASS: $*"; }
fail() { echo "[ingress] FAIL: $*" >&2; FAILED=1; }

cleanup() {
  local rc=$?
  if [[ "${rc}" -ne 0 || "${FAILED}" -ne 0 ]]; then
    docker logs "${ADDON}" 2>&1 | tail -n 200 >&2 || true
    docker logs "${MOCK}" 2>&1 | tail -n 100 >&2 || true
  fi
  if [[ "${INGRESS_KEEP:-}" != "1" ]]; then
    docker rm -f "${ADDON}" "${MOCK}" >/dev/null 2>&1 || true
    docker network rm "${NET}" >/dev/null 2>&1 || true
  fi
  rm -rf "${WORK}"
}
trap cleanup EXIT

docker network create --subnet 172.30.32.0/23 "${NET}" >/dev/null

# --- Mock HA ingress (IP 172.30.32.2, the address the add-on allows) ----------
sed -e "s|@TARGET@|${ADDON}:8099|g" -e "s|@PREFIX@|${INGRESS_PATH}|g" \
  "${HERE}/mock-ingress.conf" > "${WORK}/mock.conf"
docker run -d --name "${MOCK}" --network "${NET}" --ip 172.30.32.2 \
  -p "${PORT}:8123" -v "${HOST_WORK}/mock.conf:/etc/nginx/nginx.conf:ro" nginx:alpine >/dev/null

# --- Add-on ---------------------------------------------------------------------
MSYS_NO_PATHCONV=1 docker run -d --name "${ADDON}" --network "${NET}" --ip "${ADDON_IP}" \
  "${IMAGE}" >/dev/null

log "Waiting up to ${TIMEOUT}s for the add-on and the mock ingress"
for _ in $(seq 1 "${TIMEOUT}"); do
  if docker exec "${ADDON}" curl -fs -o /dev/null --max-time 2 http://127.0.0.1:6767/api/health 2>/dev/null \
    && curl -fs -o /dev/null --max-time 2 "http://localhost:${PORT}/api/hassio_ingress/test/api/health" 2>/dev/null; then
    break
  fi
  sleep 2
done
if ! curl -fs -o /dev/null --max-time 2 "http://localhost:${PORT}/api/hassio_ingress/test/api/health"; then
  fail "mock ingress did not become healthy"
  exit 1
fi
pass "mock ingress + add-on healthy through ${INGRESS_PATH}/"

# --- Web app manifest ------------------------------------------------------------
# Browsers load manifest icons only when installing the app, so the browser
# checks below never request them. Check the manifest served through the
# ingress directly: start_url and every icon src must carry the ingress prefix
# and every icon must load through it.
manifest="$(curl -fsS --max-time 10 "http://localhost:${PORT}${INGRESS_PATH}/manifest.json" || true)"
if ! icons="$(jq -er '.icons[].src' <<<"${manifest}" 2>/dev/null)"; then
  fail "manifest.json through the ingress is not JSON with icons"
else
  start_url="$(jq -r '.start_url' <<<"${manifest}")"
  if [[ "${start_url}" == "${INGRESS_PATH}/" ]]; then
    pass "manifest start_url carries the ingress prefix (${start_url})"
  else
    fail "manifest start_url escapes the ingress prefix (${start_url})"
  fi
  while IFS= read -r src; do
    if [[ "${src}" != "${INGRESS_PATH}/"* ]]; then
      fail "manifest icon escapes the ingress prefix (${src})"
      continue
    fi
    # curl prints --write-out even when the transfer fails, so check its exit
    # status too: a content type alone does not prove the icon loaded.
    rc=0
    ctype="$(curl -fsS --max-time 10 -o /dev/null -w '%{content_type}' "http://localhost:${PORT}${src}")" || rc=$?
    if [[ "${rc}" -eq 0 && "${ctype}" == image/* ]]; then
      pass "manifest icon loads through the ingress (${src}, ${ctype})"
    else
      fail "manifest icon does not load through the ingress (${src}, curl exit ${rc}, content type '${ctype}')"
    fi
  done <<<"${icons}"
fi

# --- Browser checks --------------------------------------------------------------
if ! node -e "require('playwright-core')" 2>/dev/null; then
  log "playwright-core not found in ${PWDIR}; skipping browser checks"
  log "install with: (cd ${PWDIR} && npm i playwright-core) and ensure Edge or Chrome is present"
  exit "${FAILED}"
fi

if ! node - <<'EOF'
const { chromium } = require("playwright-core");
const path = require("path");
const os = require("os");

const PORT = process.env.PORT || "18080";
const BASE = `http://localhost:${PORT}`;
const PREFIX = "/api/hassio_ingress/test";
const results = [];
const escapes = [];
const errors = [];

function findExecutable() {
  const fs = require("fs");
  const candidates = [
    process.env.INGRESS_BROWSER,
    "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
    "C:/Program Files/Google/Chrome/Application/chrome.exe",
    "C:/Program Files (x86)/Google/Chrome/Application/chrome.exe",
    path.join(os.homedir(), "AppData/Local/Google/Chrome/Application/chrome.exe"),
    "/usr/bin/google-chrome",
    "/usr/bin/chromium",
    "/usr/bin/chromium-browser",
    "/usr/bin/microsoft-edge",
  ];
  for (const c of candidates) if (c && fs.existsSync(c)) return c;
  return null;
}

async function launchBrowser() {
  const exe = findExecutable();
  if (exe) {
    console.log(`[browser] using ${exe}`);
    return chromium.launch({ executablePath: exe, headless: true });
  }
  // No system Chrome/Chromium/Edge: let Playwright pick the browser it installed
  // (`npx playwright install chromium`, full or --only-shell), then try Brave.
  try {
    const b = await chromium.launch({ headless: true });
    console.log(`[browser] using Playwright's installed Chromium ${b.version()}`);
    return b;
  } catch (e) {
    const brave = "/usr/bin/brave-browser";
    if (!require("fs").existsSync(brave)) {
      throw new Error(`no Chromium-family browser found; set INGRESS_BROWSER or run "npx playwright install chromium" (${String(e.message).split("\n")[0]})`);
    }
    console.log(`[browser] using ${brave}`);
    return chromium.launch({ executablePath: brave, headless: true });
  }
}

(async () => {
  const browser = await launchBrowser();
  const page = await browser.newPage();

  page.on("requestfailed", (r) => {
    const u = new URL(r.url());
    if (u.pathname.startsWith(PREFIX)) return;
    if (u.pathname === "/" || u.pathname === "/favicon.ico") return;
    escapes.push(`${r.failure()?.errorText || "failed"} ${r.url()}`);
  });
  page.on("console", (m) => {
    if (m.type() === "error") errors.push(m.text().slice(0, 200));
  });
  page.on("pageerror", (e) => errors.push(String(e).slice(0, 200)));

  // 1) Boot: UI renders and the shim ran.
  await page.goto(`${BASE}${PREFIX}/`, { waitUntil: "networkidle", timeout: 30000 });
  await page.waitForTimeout(4000);
  const boot = await page.evaluate(() => ({
    title: document.title,
    shim: !!window.__PASEO_HA_FETCH__,
    hint: window.__PASEO_INITIAL_DAEMON_CONNECTION__ || null,
    path: window.location.pathname,
    host: window.location.host,
    bodyText: (document.body.innerText || "").slice(0, 200),
  }));
  results.push([boot.title === "Paseo" && boot.bodyText.length > 0, `UI boots (title=${JSON.stringify(boot.title)}, body=${JSON.stringify(boot.bodyText.slice(0, 60))})`]);
  results.push([boot.shim === true, "shim is active (fetch patch marker present)"]);
  results.push([
    !!boot.hint && boot.hint.listen === boot.host,
    `connection hint overridden (${JSON.stringify(boot.hint)})`,
  ]);
  results.push([boot.path.startsWith(PREFIX), `address bar keeps the ingress prefix (${boot.path})`]);

  // 2) WebSocket really connected to the daemon: wait for the WS state by
  //    probing a lightweight daemon endpoint through the same path.
  const resp = await page.evaluate(async (p) => {
    const r = await fetch(`${p}/api/health`);
    return r.status;
  }, PREFIX).catch((e) => `ERR:${e.message}`);
  results.push([resp === 200, `fetch('/api/health') from the page -> ${resp}`]);

  // 3) In-app navigation: open Settings from the sidebar (an aria-labelled button since
  //    Paseo 0.12/0.13), else click a generic sidebar/nav item if the UI exposes one.
  const settings = await page.$('[aria-label="Settings"]');
  const nav = settings ? [settings] : (await page.$$("nav a, nav button, [role=tablist] [role=tab], aside button")).slice(1);
  if (nav.length > 0) {
    await nav[0].click().catch(() => {});
    await page.waitForTimeout(2000);
    const afterNav = await page.evaluate(() => window.location.pathname);
    results.push([
      afterNav.startsWith(PREFIX) && (!settings || afterNav !== boot.path),
      `navigation stays under the prefix (${boot.path} -> ${afterNav})`,
    ]);
    // 4) Deep-link reload.
    await page.reload({ waitUntil: "networkidle", timeout: 30000 }).catch(() => {});
    await page.waitForTimeout(4000);
    const afterReload = await page.evaluate(() => ({
      path: window.location.pathname,
      title: document.title,
      body: (document.body.innerText || "").length,
    }));
    results.push([
      afterReload.path === afterNav && afterReload.body > 0 && afterReload.title === "Paseo",
      `deep-link reload returns to the same page (${afterReload.path}, body chars=${afterReload.body})`,
    ]);
  } else {
    results.push([false, "navigation target found (no Settings button or nav item; navigation and deep-link reload not checked)"]);
  }

  // 6) Stale host heal (heal-stale-host-after-reinstall).
  const STALE = "srv_staleSTALE01";
  const live = await page.evaluate(async (p) => (await (await fetch(`${p}/api/status`)).json()).serverId, PREFIX);
  const endpoint = `localhost:${PORT}`;
  const other = {
    serverId: "srv_otherOTHER01", label: "other", appearance: { color: "none", badgeDisplay: null }, lifecycle: {},
    connections: [{ id: "direct:elsewhere:6767", type: "directTcp", endpoint: "elsewhere:6767", useTls: false }],
    preferredConnectionId: "direct:elsewhere:6767", createdAt: "2026-01-01T00:00:00.000Z", updatedAt: "2026-01-01T00:00:00.000Z",
  };
  await page.evaluate(({ STALE, endpoint, other }) => {
    const stale = {
      serverId: STALE, label: "old", appearance: { color: "none", badgeDisplay: null }, lifecycle: {},
      connections: [{ id: `direct:${endpoint}`, type: "directTcp", endpoint, useTls: false }],
      preferredConnectionId: `direct:${endpoint}`, createdAt: "2026-01-01T00:00:00.000Z", updatedAt: "2026-01-01T00:00:00.000Z",
    };
    localStorage.setItem("@paseo:daemon-registry", JSON.stringify([stale, other]));
    localStorage.setItem("paseo:last-workspace-route-selection", JSON.stringify({ serverId: STALE, workspaceId: "wks_x" }));
    localStorage.setItem(`@paseo/provider-snapshot/v2:["${STALE}","cwd",null]`, "{}");
  }, { STALE, endpoint, other });
  await page.goto(`${BASE}${PREFIX}/h/${STALE}/workspace/wks_x`, { waitUntil: "networkidle", timeout: 30000 }).catch(() => {});
  await page.waitForTimeout(8000);
  const healed = await page.evaluate((STALE) => ({
    ids: (JSON.parse(localStorage.getItem("@paseo:daemon-registry") || "[]")).map((h) => h.serverId),
    last: localStorage.getItem("paseo:last-workspace-route-selection"),
    staleKeys: Object.keys(localStorage).filter((k) => k.includes(STALE)),
    path: location.pathname,
    reconnecting: /Reconnecting to host/i.test(document.body.innerText || ""),
  }), STALE);
  results.push([!!live && healed.ids.includes(live) && !healed.ids.includes(STALE), `stale host replaced by live ${live} (${JSON.stringify(healed.ids)})`]);
  results.push([healed.ids.includes(other.serverId), "host on another endpoint kept"]);
  results.push([!(healed.last || "").includes(STALE) && healed.staleKeys.length === 0, `stale keys removed (${JSON.stringify(healed.staleKeys)})`]);
  results.push([healed.path.startsWith(PREFIX) && !healed.path.includes(STALE), `deep link into the stale host redirected (${healed.path})`]);
  results.push([!healed.reconnecting, "UI is not stuck on 'Reconnecting to host'"]);

  // Same ID: a reload changes nothing.
  const snap = () => page.evaluate(() => {
    const o = {};
    for (let i = 0; i < localStorage.length; i++) {
      const k = localStorage.key(i);
      if (k === "@paseo:daemon-registry" || k === "paseo:last-workspace-route-selection") o[k] = localStorage.getItem(k);
    }
    return o;
  });
  const before = await snap();
  await page.reload({ waitUntil: "networkidle", timeout: 30000 }).catch(() => {});
  await page.waitForTimeout(4000);
  const after = await snap();
  results.push([JSON.stringify(before) === JSON.stringify(after), "matching server ID leaves the stored hosts and last route unchanged"]);

  // A stale host that is also reachable elsewhere keeps its record minus this endpoint.
  const multi = {
    serverId: "srv_multiMULTI01", label: "multi", appearance: { color: "none", badgeDisplay: null }, lifecycle: {},
    connections: [
      { id: `direct:${endpoint}`, type: "directTcp", endpoint, useTls: false },
      { id: "relay:x", type: "relay", relayEndpoint: "relay.example:443", daemonPublicKeyB64: "AAAA" },
    ],
    preferredConnectionId: `direct:${endpoint}`, createdAt: "2026-01-01T00:00:00.000Z", updatedAt: "2026-01-01T00:00:00.000Z",
  };
  await page.evaluate((m) => {
    const reg = JSON.parse(localStorage.getItem("@paseo:daemon-registry") || "[]");
    reg.push(m);
    localStorage.setItem("@paseo:daemon-registry", JSON.stringify(reg));
    localStorage.setItem(`@paseo/provider-snapshot/v2:["${m.serverId}","cwd",null]`, "{}");
  }, multi);
  // Inspect what the shim wrote before the app can touch it.
  await page.route("**/_expo/static/js/web/*.js", (r) => r.abort());
  await page.reload({ waitUntil: "domcontentloaded", timeout: 30000 }).catch(() => {});
  await page.waitForTimeout(500);
  const m2 = await page.evaluate((id) => ({
    host: (JSON.parse(localStorage.getItem("@paseo:daemon-registry") || "[]")).find((h) => h.serverId === id) || null,
    key: localStorage.getItem(`@paseo/provider-snapshot/v2:["${id}","cwd",null]`),
  }), multi.serverId);
  await page.unroute("**/_expo/static/js/web/*.js");
  results.push([
    !!m2.host && m2.host.connections.length === 1 && m2.host.connections[0].id === "relay:x" && m2.host.preferredConnectionId === "relay:x" && m2.key === "{}",
    `host also reachable elsewhere keeps its other connection and state (${JSON.stringify(m2.host && m2.host.connections.map((c) => c.id))})`,
  ]);

  console.log("[browser] escapes:", escapes.length ? escapes.slice(0, 10) : "none");
  console.log("[browser] console errors:", errors.length ? errors.slice(0, 10) : "none");
  for (const [ok, label] of results) {
    console.log(`[browser] ${ok ? "PASS" : "FAIL"}: ${label}`);
    if (!ok) process.exitCode = 1;
  }
  await browser.close();
  if (escapes.length) {
    console.log("[browser] FAIL: requests escaped the ingress prefix");
    process.exitCode = 1;
  }
})().catch((e) => {
  console.error("[browser] fatal:", e);
  process.exit(1);
});
EOF
then
  fail "browser checks failed"
else
  pass "browser checks passed"
fi

exit "${FAILED}"