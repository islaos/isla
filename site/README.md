# islaOS landing page

The page at https://islaos.org for islaOS: NixOS, Hyprland and Isla, the
Quickshell desktop, as one system. The installable image does not exist
yet: everything the page shows working is the Isla desktop, which runs
today, and anything that needs the image (an installer, first boot,
islaOS updates, hardware support) carries a "Coming" mark. The waitlist is
for the first image. Static files: the repo keeps them split into small
sources, and `build.sh` bundles them for deploy. The page is promotional:
it links to nothing outside itself. The Isla repo is private, so the page
must never link to code, the repo or GitHub.

Names: islaOS is the system (the image, the waitlist, the title), Isla the
desktop (every feature, in the present tense), and Isla Files and Isla
Viewer keep their names.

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
  `assets/js/site/` wires the page (helpers and sample data, the hero's
  desk and the navigation island in `hero/`, one script per feature stage
  in `stages/` and `demos/`, the spring graph), styled by
  `assets/css/site.css` and its partials in `assets/css/site/`. The
  wallpaper stage draws its shader as CSS color
  fields that pause off screen, behind a maximized window, for a game and
  under reduced motion, as Isla's own do. All people, events, songs and
  lyrics in the sample data are invented.
- The explorer (see below): `assets/js/explorer/` and
  `assets/css/explorer.css` with its partials in `assets/css/explorer/`.
- The film slot (`#film`): the poster is `art/cover-1600x900.png`. To show
  a screen recording of the real shell, put the video under `assets/` and
  set its path in the figure's `data-video` (and `data-video-type` if it
  is not mp4); `demos/film.js` loads it lazily as a muted loop, never
  autoplays it under reduced motion, and pauses it off screen.
- `assets/img/icons/`: tiles from the Isla icon theme, used by the app
  buttons and the icon row.
- `assets/img/logo/`: the mark (master and the 16, 32 and 48 px
  drawings, one-color black and white), the white Isla wordmark and its
  dark lockup, and the islaOS wordmark and lockups (dark and light pages)
  the page header uses, drawn from Heros by `art/islaos_wordmark.py` into `islaos/`
  (lowercase "isla" in Bold, "OS" in Regular).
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
  listed in `island/glyphs.js` and every glyph the feature registry names,
  and writes `isla-glyphs.codes`, the code points the font holds. Run it
  after adding a glyph to `glyphs.js`, or when `build.sh` says a feature
  glyph is missing.
- `preview/`: screenshots of the page at 1440 and 390 px wide. Not deployed.
- `build.sh`: bundles the page into `dist/` (see below); `registry.sh`
  writes the explorer's feature registry (see below).
- `worker/waitlist.js`: the site's only server code (see Waitlist).
- `redirect/`: the second Worker, which sends `www.islaos.org` and the old
  `isla.aly.engineer` to `https://islaos.org` (see Deploy).

Each area (`island`, `files`, `site`, `explorer`) has one stylesheet entry,
`assets/css/<area>.css`, made of `@import`s of its partials in cascade
order, and an ordered run of classic `defer` scripts in `index.html`. Add a
partial to its entry and a script tag next to its area's other tags; the
build picks both up from there.

## The explorer

The hero's desk is a fake Isla desktop the visitor drives, labelled
"Demo in your browser". Its index is Isla's own Features map:

- **No hand-kept feature list.** `registry.sh` wraps the shell's
  `shell/services/guide/features.js` (the registry the Features map, the
  Settings app and the launcher read) as `assets/js/explorer/registry.js`
  (`window.IslaFeatures`), with the code points of the glyphs it names from
  `shell/services/state/Glyphs.qml`. That file is ignored by git and
  written again by every `build.sh` run; run `./registry.sh` once before
  serving the split sources. A feature added to Isla shows on the page's
  map by itself, with its line, keys and glyph, and "No demo for this one
  yet" until it gets one.
- **Tiers.** `assets/js/explorer/demos.js` lists the features that play
  for real (`try`, a view in `views/`) and the ones with a short scripted
  preview (`watch`, steps in `scripts/`); every other feature is its map
  row. `build.sh` fails when an id there, or a chapter's `data-play`
  button, is no longer a feature, and when a feature's glyph is missing
  from `isla-glyphs.woff2`.
- **The shell** (`explorer/shell/`): `core.js` registers demos and runs a
  play with a context whose timers, listeners, layers and desk attributes
  end with it; `runner.js` plays tier B steps (Replay at the end; under
  reduced motion the last frame with Back and Next); `caption.js`,
  `map.js` (search, arrows, Enter, Esc), `phone.js` (the map as a list at
  phone widths, each feature then full width), `tour.js` (Play the tour:
  every tier A feature's reel, stopped by any input) and `boot.js`.
- **Loading.** The idle desk is plain markup with its pill
  (`site/hero/desk.js`). The explorer's tags wait in
  `<template data-lazy="explorer">` and load on first intent (the pointer
  or focus on the desk, `/`, a button, a chapter's "Play in the demo") or
  when the browser is idle after load, unless Save-Data is on. Off screen
  the play and the tour stop. Keys: `/` opens the map, Esc steps back;
  Super combinations only show as keycaps.

## Run locally

From `site/`:

```sh
./registry.sh                  # once: the explorer's feature registry
python3 -m http.server 8765    # then open http://127.0.0.1:8765/
```

The page also opens straight from `file://`. This serves the split
sources, one request per partial and script.

## Build

`./build.sh` writes `dist/` (ignored by git), what the deploy uploads. It
first writes the explorer's registry (`registry.sh`) and loads it with node
(`registry-check.js`): a registry that no longer loads, or that lacks a
name the explorer reads (`all`, `keycaps`, `keyText`, `matches` and the
rest), fails the build. Then it checks the demos and glyphs (see The
explorer), and writes:

- `assets/css/<area>.css`: the entry with its `@import`s inlined in order
  by esbuild, and its `url()`s rebased onto the fonts copied next to it.
- `assets/js/<area>.js`: the area's scripts joined in the order of their
  tags in `index.html`, under one `'use strict'` (every part is strict
  already; the build fails on one that is not).
- `index.html`, with each area's run of script tags replaced in place by
  one tag for its bundle (the explorer's inside its template).
- the fonts with their licenses, `assets/img/`, `assets/favicon/`,
  `favicon.ico` and the exported artwork in `art/`.
- `_headers`, the security headers (see Deploy).

It takes esbuild and node from `PATH`, or else from the flake's pinned nixpkgs
through `nix shell`. `nix build .#site` (from the repo root) runs the same
script in a clean build, over a source rooted at the repo so the shell's
`features.js` and `Glyphs.qml` are in it, and `nix flake check` builds it
too: a registry that stops parsing, a demo for a removed feature or a
missing glyph fails both. To preview the deployed page:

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
form's `data-sitekey`) accepts `islaos.org` (and still `isla.aly.engineer`,
which now only redirects). The Worker checks no hostname of its own: a
request with an `Origin` header must come from the page's own origin, so
`/api/waitlist` works on whichever host serves the page. The form needs the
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

Two Workers, both configured in `site/`, both deployed by hand:

- **`isla-site`** (`wrangler.jsonc`): the static assets of `dist/` plus the
  waitlist Worker, on the custom domain `islaos.org`. Its `run_worker_first`
  is only `/api/*`, so every page and asset is served without running a
  Worker. Its `build.command` runs `./build.sh`, so every wrangler command
  that uploads builds `dist/` first from the working tree.
- **`isla-redirect`** (`redirect/wrangler.jsonc`, `redirect/worker.js`): owns
  `www.islaos.org` and the old `isla.aly.engineer`, and answers every
  request on them with a 301 to the same path and query on
  `https://islaos.org`. Old links keep working; a waitlist form left open
  on the old host fails until the tab is reloaded (the 301 turns its POST
  into a cross-origin GET). Keeping those hosts off `isla-site` is what
  lets `islaos.org` skip the Worker for assets.

`build.sh` writes `dist/_headers`, which Cloudflare's static assets send on
every page and asset: a Content Security Policy (the page's own origin,
plus `challenges.cloudflare.com` for Turnstile's script and frame, and
inline style attributes for the memory chart's widths), HSTS for a year
with subdomains, `nosniff`, a `strict-origin-when-cross-origin` referrer
and no framing.

Cloudflare manages each custom domain's DNS record and certificate. A
custom domain belongs to one Worker at a time, and a deploy sets a
Worker's whole set of custom domains, so a plain `wrangler deploy` of
`isla-site` would drop `isla.aly.engineer` before `isla-redirect` takes it.
Deploys are manual, never from CI. Once, before the first deploy: turn on
Always Use HTTPS in the islaos.org zone, under SSL/TLS, Edge Certificates
(wrangler's token cannot change zone settings). Then, from `site/`, with no
moment where `isla.aly.engineer` has no Worker:

```sh
wrangler login     # once, if `wrangler whoami` says you are logged out
wrangler deploy --dry-run && wrangler deploy --dry-run --config redirect/wrangler.jsonc

# 1. isla-site holds both hosts for a moment
wrangler deploy --domain islaos.org --domain isla.aly.engineer

# 2. verify: both answer 200 with the new page
curl -sI https://islaos.org/ | head -1
curl -sI https://isla.aly.engineer/ | head -1

# 3. the redirect takes isla.aly.engineer over (answer yes to the move,
#    and to a DNS conflict for www if one is asked)
wrangler deploy --config redirect/wrangler.jsonc

# 4. verify the 301s keep path and query
curl -sI 'https://isla.aly.engineer/a?b=1' | grep -iE '^(HTTP|location)'
curl -sI 'https://www.islaos.org/a?b=1' | grep -iE '^(HTTP|location)'
```

Both should answer `301` with `location: https://islaos.org/a?b=1`. Later
`wrangler deploy` runs of `isla-site` (its config lists only islaos.org)
leave `isla.aly.engineer` with `isla-redirect`. After a few weeks, remove
`isla.aly.engineer` from the Turnstile widget's hostnames.

Wrangler writes its cache to `site/.wrangler/`, ignored by the repo's
`.gitignore`; it is outside `dist/`, so it is never uploaded.
