## Why

Paseo 0.19.0 splits its web app manifest icons: `pwa-icon-192.png` and `pwa-icon-512.png` are now `purpose: "any"`, and two new files, `/pwa-icon-maskable-192.png` and `/pwa-icon-maskable-512.png`, are `purpose: "maskable"`. The ingress adapter (`paseo/rootfs/opt/paseo-ha/nginx/paseo.conf.tpl`) rewrote only the two old icon paths to carry the ingress prefix. Served through the sidebar panel, the 0.19.0 manifest would point the maskable icons at `/pwa-icon-maskable-*.png` on Home Assistant itself, outside the add-on, so a browser installing Paseo from the panel as an app (Android, Chrome) would not get them. `ingress-web-ui` requires static assets to work under the ingress prefix; this change keeps that true for 0.19.0.

The browser suite did not and could not notice: a browser only requests manifest icons when it installs the app, so no request escaped the prefix during the browser checks. `paseo-anchors.sh --diff 0.18.2 0.19.0` found it (`manifest.json: "/pwa-icon-*.png"` 2 → 4).

## What Changes

- `nginx/paseo.conf.tpl`: replace the two per-file `sub_filter` lines (`"/pwa-icon-192.png"`, `"/pwa-icon-512.png"`) with one prefix rule, `sub_filter '"/pwa-icon-' '"$http_x_ingress_path/pwa-icon-'`, which covers every PWA icon of 0.18.x and 0.19.0 and any later size or purpose with the same file prefix. Like the other rules it applies only to JavaScript, JSON and CSS responses and with an empty `X-Ingress-Path` (direct port) leaves the paths unchanged.
- `paseo/tests/ingress/run.sh`: a manifest check that runs before the browser checks (so also without Playwright): fetch `manifest.json` through the mock ingress, require `start_url` to be the ingress path and every icon `src` to start with it, and load every icon through the ingress expecting a successful transfer with an `image/*` content type. When `playwright-core` is missing the suite still skips the browser checks, but now exits with the manifest check's result instead of 0.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ingress-web-ui`: ADDED requirement "Installable web app under ingress": the manifest served through the ingress carries the ingress prefix in `start_url` and every icon `src`, and every listed icon loads through the ingress. The existing requirement "Fully functional UI under ingress" (static assets work under the prefix) is unchanged; the new requirement makes the manifest part explicit and testable, since browsers only request manifest icons when installing the app.

## Impact

- `paseo/rootfs/opt/paseo-ha/nginx/paseo.conf.tpl` (shipped; released with the version bump of `bump-paseo-0-19-0` in the same PR).
- `paseo/tests/ingress/run.sh` (test only).
- `openspec/specs/ingress-web-ui/spec.md` (new requirement, applied on archive).
