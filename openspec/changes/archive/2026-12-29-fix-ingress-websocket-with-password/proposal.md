## Why

With the add-on's `password` set and port 6767 mapped, nginx authenticates the sidebar to the daemon. For WebSockets it did that twice: the `Authorization: Bearer` header on every proxied request (the upgrade included) and a `paseo.bearer.<password>` subprotocol appended to `Sec-WebSocket-Protocol`. The daemon answers an upgrade with the bearer subprotocol it was offered, so the `101` answer carried `Sec-WebSocket-Protocol: paseo.bearer.<password>` back to a browser that had asked for no subprotocol (the web UI only offers one when it has its own password, never on the ingress host). Browsers must fail such a handshake (RFC 6455 4.1, WHATWG WebSocket), and the answer also handed the add-on's password to the browser.

Found on this bump because Paseo 0.23.0 checks a WebSocket's password only at the client's hello (`passwordOnOpen` in `websocket-server.js`; before it was checked right after the upgrade), so the direct-port test's hello-less `curl` checks stopped proving anything and were replaced by full handshakes with Paseo's own CLI. Reproduced on the published **0.22.4-1** image and on 0.23.0 behind the test's ingress proxy: Node's spec-compliant `WebSocket` (no subprotocol requested) through nginx fails with `1006`, the CLI fails with "Server sent a subprotocol but none was requested", and the `101` answer contains the password. So the sidebar's WebSocket has not worked in browsers for users with a direct-port password; the existing checks only looked at the `101` status. Users without a password are not affected (nginx adds nothing).

## What Changes

- `nginx/render.js` and `nginx/paseo.conf.tpl`: stop adding the `paseo.bearer.*` subprotocol (the `$paseo_ws_protocols` map and its `proxy_set_header`). The `Authorization: Bearer` header nginx already sets on every request carries the password on the upgrade; the daemon reads it there first (0.22.4 and 0.23.0: `extractHttpBearerToken(request.headers.authorization) ?? <subprotocol>`). The daemon then answers only with a subprotocol the client offered, and the password never reaches the browser. Checked live in the 0.23.0 image: with the map removed, the CLI through ingress is admitted without a password, a browser-like WebSocket opens with no subprotocol, and a client on `:6767` without the password is still refused.
- Direct-port test, case A: the `101` check also requires that the answer names no subprotocol and does not contain the password, and a spec-compliant WebSocket client (Node's) must open through ingress. The two log-grep checks after hello-less upgrades are replaced by Paseo CLI handshakes: through ingress without a password admitted; on `:6767` a wrong password refused (and "Refused a daemon password" logged), the right one admitted.

Note: Paseo marks password-on-upgrade (header and subprotocol alike) as a compatibility path (`COMPAT(headerAuth): added in v0.9.1, remove after 2027-03-24`). Both the old and the new nginx setup depend on it; the CI direct-port test (CLI through ingress) fails on the bump that removes it, which is when the add-on needs another way to authenticate the sidebar. The `bundle: paseo.bearer.<token>` count in `paseo-anchors.sh` stays as a review aid (the web UI still uses that subprotocol for its own direct connections); only the script's header comment and the README's "Bumping Paseo" section are reworded to say what the adapter relies on now.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ingress-web-ui`: MODIFIED requirement "Optional password-protected direct port": new scenario that the sidebar keeps working with a direct-port password and the password never reaches the browser.

## Impact

- `paseo/rootfs/opt/paseo-ha/nginx/render.js`, `paseo/rootfs/opt/paseo-ha/nginx/paseo.conf.tpl` (shipped; released with the version bump of `bump-paseo-0-23-0` in the same PR).
- `paseo/CHANGELOG.md`.
- `paseo/tests/direct-port/run.sh` (test only).
- `.github/scripts/paseo-anchors.sh` (header comment only, output unchanged) and `README.md` ("Bumping Paseo"), not shipped.
- `openspec/specs/ingress-web-ui/spec.md` (modified requirement, applied on archive).
