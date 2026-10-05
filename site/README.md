# Isla landing page

The page at https://isla.aly.engineer for Isla, the Quickshell "dynamic
island" desktop shell. Plain static files, no build step. The page is
promotional: it links to nothing outside itself. The Isla repo is private,
so the page must never link to code, the repo or GitHub.

All paths below are relative to `site/`.

- `index.html`, `assets/`: the page. `assets/js/island/` recreates the
  pill and its states; `assets/js/files/` (with `assets/css/files.css` and
  its partials in `assets/css/files/`) recreates Isla Files and the
  WhatsApp picker on sample files;
  `assets/js/site/` wires the page (helpers and sample data, the hero
  island, one script per feature stage, the spring graph), styled by
  `assets/css/site.css` and its partials in `assets/css/site/`.
- `assets/img/icons/`: tiles from the Isla icon theme, used by the app
  buttons and the icon row.
- `art/`: exported artwork (the OG image is `art/og-1200x630.png`).
  `art/render.sh` re-renders it from `art/src/` with headless Chrome.
- `assets/fonts/subset.sh`: rebuilds `isla-glyphs.woff2` from the glyphs
  listed in `island/glyphs.js`, after adding one there.
- `preview/`: screenshots of the page at 1440 and 390 px wide. Not deployed.

## Run locally

From `site/`:

```sh
python3 -m http.server 8765    # then open http://127.0.0.1:8765/
```

The page also opens straight from `file://`.

## Deploy

Cloudflare Workers static assets, configured in `wrangler.jsonc`: the
`isla-site` Worker serves `site/` (minus `.assetsignore`) on the custom
domain `isla.aly.engineer`, which Cloudflare manages the DNS record and
certificate for.

Deploys are manual, never from CI. From `site/`:

```sh
wrangler login     # once, if `wrangler whoami` says you are logged out
wrangler deploy --dry-run    # optional: check what would be uploaded
wrangler deploy
```

Wrangler writes its cache to `site/.wrangler/`, ignored by the repo's
`.gitignore` and by `.assetsignore`.
