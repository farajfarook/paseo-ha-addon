# Tasks

## 1. Adapter
- [x] 1.1 `nginx/paseo.conf.tpl`: one `"/pwa-icon-` prefix `sub_filter` instead of the two per-file rules

## 2. Tests
- [x] 2.1 `paseo/tests/ingress/run.sh`: manifest `start_url` and every icon `src` carry the ingress prefix, and every icon loads through the ingress as `image/*`
- [x] 2.2 Negative check: the new manifest check fails on the 0.19.0 image with the old two per-file rules
- [x] 2.3 Ingress suite passes on the built image
