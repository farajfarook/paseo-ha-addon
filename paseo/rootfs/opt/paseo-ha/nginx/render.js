#!/usr/bin/env node
// Renders the nginx ingress config (design D3 + D4 seam). Called by
// /etc/paseo-ha/init.d/50-nginx.sh. Done in node because the password has to be
// escaped for nginx conf strings, which is fragile with sed.
//
// Usage: node render.js <template> <output>
// Env:   PASEO_HA_NGINX_PASSWORD  set when the direct port is enabled with a
//                                 password (PASEO_PASSWORD is exported); empty
//                                 means the daemon upstream needs no auth.
//        PASEO_HA_SERVER_ID       the daemon's server ID, rendered into the shim
//                                 tag; anything outside [A-Za-z0-9_:-]{1,128}
//                                 renders as empty (the shim then skips its heal).
"use strict";

const fs = require("fs");

function escapeNginxString(value) {
  return String(value)
    .replace(/\\/g, "\\\\")
    .replace(/"/g, '\\"')
    .replace(/[\r\n]+/g, " ")
    .replace(/#/g, "\\#");
}

const [tplPath, outPath] = process.argv.slice(2);
if (!tplPath || !outPath) {
  console.error("usage: render.js <template> <output>");
  process.exit(2);
}

let tpl;
try {
  tpl = fs.readFileSync(tplPath, "utf8");
} catch (err) {
  console.error(`render.js: cannot read ${tplPath}: ${err.message}`);
  process.exit(1);
}

const password = escapeNginxString(process.env.PASEO_HA_NGINX_PASSWORD || "");
let authHttp = "";
if (password) {
  // Plain bearer on every proxied request, WebSocket upgrades included: the
  // daemon takes the password of a WebSocket from the upgrade's Authorization
  // header. The browser never sends its own Authorization, so an unconditional
  // override is safe. No paseo.bearer.* subprotocol is added: the daemon answers
  // with the bearer subprotocol it was offered, and a browser that asked for no
  // subprotocol fails the handshake on that answer (it would also hand the
  // password to the browser).
  authHttp = `        proxy_set_header Authorization "Bearer ${password}";`;
}

const rawServerId = String(process.env.PASEO_HA_SERVER_ID || "").trim();
const serverId = /^[A-Za-z0-9_:-]{1,128}$/.test(rawServerId) ? rawServerId : "";

const conf = tpl
  .replace(/@SERVER_ID@/g, serverId)
  .replace(/@UPSTREAM_AUTH_HTTP@/g, authHttp);

try {
  fs.writeFileSync(outPath, conf, { mode: 0o600 });
  fs.chmodSync(outPath, 0o600);
} catch (err) {
  console.error(`render.js: cannot write ${outPath}: ${err.message}`);
  process.exit(1);
}