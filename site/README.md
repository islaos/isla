# Isla landing page

The page at https://isla.aly.engineer for Isla, the Quickshell "dynamic
island" shell in [host-config](https://github.com/alysnnix/host-config)
(`home/features/desktop/hyprland/isla`). Plain static files, no build step.

- `index.html`, `assets/`: the page. `assets/js/island.js` recreates the
  pill and its states; `assets/js/site.js` wires the page.
- `art/`: exported artwork (the OG image is `art/og-1200x630.png`).
  `art/render.sh` re-renders it from `art/src/` with headless Chrome.
- `assets/fonts/subset.sh`: rebuilds `isla-glyphs.woff2` from the glyphs
  listed in `island.js`, after adding one there.
- `preview/`: screenshots of the page at 1440 and 390 px wide. Not deployed.

## Run locally

```sh
python3 -m http.server 8765    # then open http://127.0.0.1:8765/
```

The page also opens straight from `file://`.

## Deploy

Cloudflare Workers static assets, configured in `wrangler.jsonc`: the
`isla-site` Worker serves this folder (minus `.assetsignore`) on the custom
domain `isla.aly.engineer`, which Cloudflare manages the DNS record and
certificate for.

```sh
wrangler login     # once, if `wrangler whoami` says you are logged out
wrangler deploy
```
