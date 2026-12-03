# Tasks

## 1. Adapter
- [x] 1.1 `nginx/paseo.conf.tpl`: one `"/pwa-icon-` prefix `sub_filter` instead of the two per-file rules

## 2. Spec
- [x] 2.1 `ingress-web-ui` delta: ADDED requirement "Installable web app under ingress" with scenarios for `start_url` and every icon

## 3. Tests
- [x] 3.1 `paseo/tests/ingress/run.sh`: manifest `start_url` and every icon `src` carry the ingress prefix, and every icon loads through the ingress as `image/*` (a failed transfer fails the check); a failed manifest check fails the suite also when the browser checks are skipped for lack of playwright-core
- [x] 3.2 Negative check: the new manifest check fails on the 0.19.0 image with the old two per-file rules
- [x] 3.3 Ingress suite passes on the built image
