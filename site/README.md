# Isla landing page

The page at https://isla.aly.engineer for Isla, the Quickshell "dynamic
island" desktop shell. Static files: the repo keeps them split into small
sources, and `build.sh` bundles them for deploy. The page is promotional:
it links to nothing outside itself. The Isla repo is private, so the page
must never link to code, the repo or GitHub.

All paths below are relative to `site/`.

- `index.html`, `assets/`: the page. `assets/js/island/` (with
  `assets/css/island.css` and its partials in `assets/css/island/`) recreates the
  pill and its states: the shared views in `views/`, and one folder per
  part of the shell (`glances/` the glance rows and cards, `deck/` the
  carousel with its bubbles, quick actions and edit mode, `notify/`,
  `calendar/`, `music/`, `slack/`, `whatsapp/`, `control/` the Control
  center, `capture/` Capture's bar and the recording row), each glance registered in
  `Isla.Glances`; `themes/` (css only) holds the scoped Light, Palette
  and custom themes. `assets/js/files/` (with `assets/css/files.css` and
  its partials in `assets/css/files/`) recreates Isla Files and the
  WhatsApp picker on sample files;
  `assets/js/site/` wires the page (helpers and sample data, the hero
  island, one script per feature stage in `stages/` and `demos/`, the
  spring graph), styled by `assets/css/site.css` and its partials in
  `assets/css/site/`. The wallpaper stage draws its shader as CSS color
  fields that pause off screen, behind a maximized window, for a game and
  under reduced motion, as Isla's own do. All people, events, songs and
  lyrics in the sample data are invented.
- The film slot (`#film`): the poster is `art/cover-1600x900.png`. To show
  a screen recording of the real shell, put the video under `assets/` and
  set its path in the figure's `data-video` (and `data-video-type` if it
  is not mp4); `demos/film.js` loads it lazily as a muted loop, never
  autoplays it under reduced motion, and pauses it off screen.
- `assets/img/icons/`: tiles from the Isla icon theme, used by the app
  buttons and the icon row.
- `assets/img/logo/`: the mark (master and the 16, 32 and 48 px
  drawings, one-color black and white), the white wordmark and the dark
  horizontal lockup the page header uses.
- `assets/favicon/`: favicons, touch and manifest icons and
  `site.webmanifest`, linked from the `<head>`; `favicon.ico` is also at
  the site root for clients that ask for `/favicon.ico`.
- `assets/fonts/`: Heros, Instrument Sans and the Isla glyphs, each with
  its `LICENSE-*.txt`.
- `art/`: exported artwork: the OG image `art/og-1200x630.png`, the
  square `social-1080x1080`, `portrait-1080x1350`, the portfolio
  `cover-1600x900`, and the logo mark and wordmark as SVG and PNG.
  `art/render.sh` re-renders every PNG from its source in `art/src/` with
  headless Chrome. The artwork pages draw with the brand kit in
  `art/src/kit/` (tokens, mark, wordmark and pill views, ported from the
  identity package) and `art.js`/`art.css`; they load only relative
  files, so they work over `file://`.
- `assets/fonts/subset.sh`: rebuilds `isla-glyphs.woff2` from the glyphs
  listed in `island/glyphs.js`, after adding one there.
- `preview/`: screenshots of the page at 1440 and 390 px wide. Not deployed.
- `build.sh`: bundles the page into `dist/` (see below).
- `worker/waitlist.js`: the site's only server code (see Waitlist).

Each area (`island`, `files`, `site`) has one stylesheet entry,
`assets/css/<area>.css`, made of `@import`s of its partials in cascade
order, and an ordered run of classic `defer` scripts in `index.html`. Add a
partial to its entry and a script tag next to its area's other tags; the
build picks both up from there.

## Run locally

From `site/`:

```sh
python3 -m http.server 8765    # then open http://127.0.0.1:8765/
```

The page also opens straight from `file://`. This serves the split
sources, one request per partial and script.

## Build

`./build.sh` writes `dist/` (ignored by git), what the deploy uploads:

- `assets/css/<area>.css`: the entry with its `@import`s inlined in order
  by esbuild, and its `url()`s rebased onto the fonts copied next to it.
- `assets/js/<area>.js`: the area's scripts joined in the order of their
  tags in `index.html`, under one `'use strict'` (every part is strict
  already; the build fails on one that is not).
- `index.html`, with each area's run of script tags replaced in place by
  one tag for its bundle.
- the fonts with their licenses, `assets/img/`, `assets/favicon/`,
  `favicon.ico` and the exported artwork in `art/`.

It takes esbuild from `PATH`, or else from the flake's pinned nixpkgs
through `nix shell`. `nix build .#site` (from the repo root) runs the same
script in a clean build, and `nix flake check` builds it too. To preview
the deployed page:

```sh
./build.sh && python3 -m http.server 8765 -d dist
```

## Waitlist

The email form sits in the hero, under the lede; the header and outro
buttons scroll to it and focus it (`assets/js/site/waitlist.js`). Each
submission runs a Cloudflare Turnstile challenge (managed mode: it shows a
checkbox under the form only when Cloudflare wants a click) and posts
`{ email, website, token }` to `/api/waitlist`. `worker/waitlist.js`
answers that path (the assets config runs it first only for `/api/*`), in
this order:

- `WAITLIST_LIMIT`: at most 5 attempts a minute per IPv4 address or IPv6
  /64, else 429. Cloudflare counts it per location, and some networks
  reach a different location on each request, so it slows a flood without
  stopping it; Turnstile is the check that holds.
- the honeypot: a hidden `website` field; a request that fills it gets a
  success and is not stored.
- the email: valid and at most 254 characters, else 400.
- the token (`worker/guard.js`): checked with Turnstile's siteverify
  against the `TURNSTILE_SECRET` Worker secret, else 403. Tokens count
  once, so the form resets the widget after every submission.

A passing address is stored, trimmed and lowercased, in the `WAITLIST` KV
namespace as `email:<address>` with its `joinedAt` date; joining twice
keeps the first. The Turnstile widget ("isla waitlist", site key in the
form's `data-sitekey`) accepts only `isla.aly.engineer`. The form needs the
Worker, so the static servers above show its error. To try it locally,
with a local KV and Cloudflare's test keys (on localhost the page uses the
always-passing test site key; the `2x...AA` secret makes every check fail):

```sh
wrangler dev --local --var TURNSTILE_SECRET:1x0000000000000000000000000000000AA
# add --compatibility-date with an older date if workerd says it is too new
```

To read the list (drop `--remote` for the local one):

```sh
wrangler kv key list --binding WAITLIST --remote
wrangler kv key get --binding WAITLIST --remote 'email:someone@example.com'
```

## Deploy

Cloudflare Workers static assets plus the waitlist Worker, configured in
`wrangler.jsonc`: the `isla-site` Worker serves `dist/` on the custom domain
`isla.aly.engineer`, which Cloudflare manages the DNS record and
certificate for. Its `build.command` runs `./build.sh`, so every wrangler
command that uploads builds `dist/` first from the working tree.

Deploys are manual, never from CI. From `site/`:

```sh
wrangler login     # once, if `wrangler whoami` says you are logged out
wrangler deploy --dry-run    # optional: build and check what would be uploaded
wrangler deploy
```

The `WAITLIST` binding has no `id`: the first `wrangler deploy` creates the
namespace and binds it.

Wrangler writes its cache to `site/.wrangler/`, ignored by the repo's
`.gitignore`; it is outside `dist/`, so it is never uploaded.
