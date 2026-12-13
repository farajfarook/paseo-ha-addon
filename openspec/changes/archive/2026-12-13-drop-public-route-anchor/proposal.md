## Why

`paseo-anchors.sh --check 0.21.2` fails: the anchor `server: app.use("/public")` (a count of `use("/public` in `@getpaseo/server`'s `bootstrap.js`) dropped from 1 to 0. Paseo 0.21.2 removed the unused `/public` static file route from the daemon (upstream #13070, `### Security`). The `bootstrap.js` diff shows exactly that: `const staticDir = config.staticDir` and `app.use("/public", express.static(staticDir))` are gone, nothing else in the file touches `/public`, and the route served the daemon's relative `public` directory, which Paseo never ships and the add-on never creates. CI (`lint.yaml`) runs `--check` for the pinned version, so the bump cannot pass without this change.

The add-on does not rely on that route. Nothing in `nginx/paseo.conf.tpl`, `render.js`, the init scripts or the test suites requests `/public`. `shim.js` still prefixes same-host `/public/` requests with the ingress path (design D3 in the archived `add-paseo-ha-addon` change); with the route gone such a request reaches the daemon and gets its normal 404 for an unknown path instead of a file, which is the same answer it gave before for any file that did not exist in that empty directory. The `"/public/"` literal in `web-ui.js` (the SPA fallback skips `/public/` paths) is unchanged and its anchor stays.

## What Changes

- `.github/scripts/paseo-anchors.sh`: remove the `server: app.use("/public")` count. The thing it guarded was removed upstream on purpose and the adapter does not use it, so there is no replacement anchor; every other anchor is unchanged.

Proof: with the change, `--check` passes for 0.21.1 and 0.21.2, and `--diff 0.21.1 0.21.2` only moves the `__common-<hash>.js` content hash. On a copy of the 0.21.2 package with the `/api/health` route renamed, the report still shows `server: GET /api/health route 0`, so `--check` keeps failing on a broken package.

No spec describes the anchor script (`grep -rn paseo-anchors openspec/specs` is empty), so this is a tooling-only change (`skip_specs`). `shim.js` is not changed.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (`skip_specs`).

## Impact

- `.github/scripts/paseo-anchors.sh` (CI tooling, not shipped in the image).
