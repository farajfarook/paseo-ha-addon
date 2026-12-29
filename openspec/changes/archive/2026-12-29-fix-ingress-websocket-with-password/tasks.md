# Tasks

## 1. Implementation
- [x] 1.1 `render.js`/`paseo.conf.tpl`: drop the `paseo.bearer.*` subprotocol map and header; keep the `Authorization` bearer
- [x] 1.2 CHANGELOG line (sidebar with a direct-port password)
- [x] 1.3 README "Bumping Paseo" and the `paseo-anchors.sh` header comment: what the adapter relies on for the password (comment only)

## 2. Verification
- [x] 2.1 Direct-port case A: upgrade answer without subprotocol or password; browser-like WebSocket opens through ingress; CLI through ingress admitted without a password; `:6767` wrong password refused and logged, right password admitted
- [x] 2.2 Negative: the published 0.22.4-1 image fails the new handshake checks
- [x] 2.3 ingress suite and all other suites pass on the final image
