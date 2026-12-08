# islaOS landing page

The page at https://islaos.org for islaOS: NixOS, Hyprland and Isla, the
Quickshell desktop, as one system. The installable image does not exist
yet: everything the page shows working is the Isla desktop, which runs
today, and anything that needs the image (an installer, first boot,
islaOS updates, hardware support) carries a "Coming" mark. The waitlist is
for news about islaOS, starting with the first image. Static files: the
repo keeps them split into small
sources, and `build.sh` bundles them for deploy. The page is promotional:
it links to nothing outside itself. The one exception is the privacy
policy, `privacy.html`, which links to the policies of the services the
site uses (Cloudflare Turnstile, framebudget and Google Analytics) and
nothing else. The Isla repo is private, so no page may ever link to code,
the repo or GitHub.

Names: islaOS is the system (the image, the waitlist, the title), Isla the
desktop (every feature, in the present tense), and Isla Files and Isla
Viewer keep their names.

All paths below are relative to `site/`.

- `privacy.html`: the privacy policy at `/privacy` (see Privacy), styled
  by `assets/css/site/pages/privacy.css`, linked from the footer and from
  the line under the waitlist form.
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
- `package.json`, `package-lock.json`: framebudget, the page's one npm
  dependency, inlined and bundled by the build (see Device budget).
- `assets/js/budget/budget.js`: the device budget (see Device budget).
- `worker/waitlist.js`: the site's only server code (see Waitlist).
- `redirect/`: the second Worker, which sends `www.islaos.org` and the old
  `isla.aly.engineer` to `https://islaos.org` (see Deploy).

Each area (`island`, `files`, `site`, `explorer`) has one stylesheet entry,
`assets/css/<area>.css`, made of `@import`s of its partials in cascade
order, and an ordered run of classic `defer` scripts in `index.html`. Add a
partial to its entry and a script tag next to its area's other tags; the
build picks both up from there.

## The explorer

The hero's desk is a live, fake Isla desktop the visitor drives, labelled
"Demo in your browser". Nothing on it moves on the visitor's behalf: every
state comes from a click, a key, a Features pick or a Simulate row.

- **No hand-kept feature list.** `registry.sh` wraps the shell's
  `shell/services/guide/features.js` (the registry the Features map, the
  Settings app and the launcher read) as `assets/js/explorer/registry.js`
  (`window.IslaFeatures`), with the code points of the glyphs it names from
  `shell/services/state/Glyphs.qml`. That file is ignored by git and
  written again by every `build.sh` run; run `./registry.sh` once before
  serving the split sources. The Features map is an index: a pick puts the
  desk in that feature's live state (`desk/reach.js`) and the caption says
  how Isla reaches it. `build.sh` fails when an id in `desk/reach.js`, or a
  chapter's `data-play` button, is no longer a feature, and when a
  feature's glyph is missing from `isla-glyphs.woff2`.
- **The desk** (`explorer/desk/`): the resting pill is the real deck
  (glances, cards, quick actions, bubbles, edit mode) and a click on Home
  opens the panel with its dock, tray, history and tools (`pill.js`); one
  song clock (`music.js`); notifications as a temporary glance, an ear
  while the island is busy, the banner with Reply, Pending and Do not
  disturb (`notify.js`); invented windows on four workspaces to focus,
  drag, maximize, close and reopen (`windows.js`, `window-apps.js`); the
  wallpaper, drawn images or `IslaWall`'s shaders with the shell's pause
  reasons (`wall.js`); the meeting and Join (`meeting.js`).
- **Apps** (`explorer/apps/`): every app registers a manifest in
  `IslaApps` (`apps/registry.js` holds the contract; `view` names the view
  when it differs from the id, `act` handles a banner chip, `dock: false`
  keeps it out of the dock). `apps/core/` wraps Spotify, Slack, WhatsApp
  and Files; `desk/apps.js` opens any registered app by growing the pill
  into its view, from the dock, the launcher, its notification or its keys.
- **Surfaces** (`explorer/views/`, `explorer/system/`): what grows over the
  desk, one at a time: the launcher with its `=`, `:` and `>` modes,
  Capture and its tools, the Wallpaper and theme page, the switcher, the
  overview, the Control center and its pages, the session, polkit, the
  System card, NixOS switch, Scratchpad and Agents.
- **The shell** (`explorer/shell/`): `core.js` (the desk's state and
  events, and opening and closing a surface with a context whose timers,
  listeners and layers end with it), `caption.js`, `keys.js`, `map.js`,
  `phone.js` (the map as a list at phone widths over the portrait desk),
  `simulate.js` (the menu of every app's sample notifications and a few
  system events) and `boot.js`.
- **Keys.** While the pointer or the keyboard is on the explorer, Isla's
  binds from `modules/hyprland.lua` work, with Alt standing in for Super
  (browsers keep Super), Ctrl+Alt for Super+Alt, Alt+Q for Alt+Tab and a
  tap of Alt for the launcher; the real Super, Print and media keys work
  when the browser lets them through. The caption shows the real keys and
  the stand-in. Everything is also reachable by clicking.
- **Loading.** The idle desk is plain markup with its pill
  (`site/hero/desk.js`). The explorer's tags wait in
  `<template data-lazy="explorer">` and load on first intent (the pointer
  or focus on the desk, `/`, a button, a chapter's "Play in the demo") or
  when the browser is idle after load, unless Save-Data is on. Off screen
  what is open closes and the wallpaper holds still.

## Run locally

From `site/`:

```sh
./registry.sh                  # once: the explorer's feature registry
python3 -m http.server 8765    # then open http://127.0.0.1:8765/
```

The page also opens straight from `file://`. This serves the split
sources, one request per partial and script, without the device budget:
its boot script is inlined only by the build, so every effect runs.

## Build

`./build.sh` writes `dist/` (ignored by git), what the deploy uploads. It
first installs `package-lock.json` with `npm ci` when `node_modules/` is
missing or older than the lockfile, then writes the explorer's registry
(`registry.sh`) and loads it with node
(`registry-check.js`): a registry that no longer loads, or that lacks a
name the explorer reads (`all`, `keycaps`, `keyText`, `matches` and the
rest), fails the build. Then it checks the explorer's feature ids and glyphs (see The
explorer), and writes:

- `assets/css/<area>.css`: the entry with its `@import`s inlined in order
  by esbuild, and its `url()`s rebased onto the fonts copied next to it.
- `assets/js/<area>.js`: the area's scripts joined in the order of their
  tags in `index.html`, under one `'use strict'` (every part is strict
  already; the build fails on one that is not).
- `index.html`, with each area's run of script tags replaced in place by
  one tag for its bundle (the explorer's inside its template), and
  framebudget's boot script inlined at the `<!-- framebudget: ... -->`
  marker, first in `<head>` (see Device budget); `privacy.html` likewise.
- `assets/js/budget/`: `budget.js` bundled by esbuild as an ES module
  with framebudget's core, and its diagnostics panel as a chunk the core
  loads only on `?framebudget`.
- the fonts with their licenses, `assets/img/`, `assets/favicon/`,
  `favicon.ico` and the exported artwork in `art/`.
- `_headers`, the security headers (see Deploy).
- `llms.txt`, for AI agents asked about Isla: `llms/llms.md` (the prose:
  what Isla and islaOS are, what runs today and what is coming, how to
  answer, the page's sections) with every feature of the registry written
  in at its `<!-- features -->` marker by `llms/llms.js`, so a feature
  added to Isla reaches it with no edit. Change the prose when the page's
  claims change. The page links it from the footer and a `rel="alternate"`
  link in `<head>`; the split sources served locally have no `llms.txt`,
  only `dist/` does.

It takes esbuild and node (and npm, when it has to install) from `PATH`,
or else from the flake's pinned nixpkgs through `nix shell`. `nix build
.#site` (from the repo root) runs the same script in a clean build, over a
source rooted at the repo so the shell's `features.js` and `Glyphs.qml`
are in it, with `node_modules/` built from `package-lock.json` by nixpkgs'
`importNpmLock`; `nix flake check` builds it too: a registry that stops
parsing, a demo for a removed feature or a missing glyph fails both. To
preview the deployed page:

```sh
./build.sh && python3 -m http.server 8765 -d dist
```

## Device budget

[framebudget](https://framebudget.dev) (`framebudget` on npm, pinned by
`package-lock.json`) decides per device which effects the page can afford;
`assets/js/budget/budget.js` lists them in its header. All three are from
the library's default registry:

| Effect | Here |
|---|---|
| `entrances` | the page's motion: the island's springs, the tagline's reveal, the demos' played steps, smooth scrolling, every transition and animation; without it the page moves as under reduced motion and holds still |
| `shimmer` | the loops that run on their own: the wallpaper stage and the explorer desk's shader, the music wave, the meeting, call and recording pulses, the speaking ring; without it each holds its reduced-motion frame |
| `blur` | the island's content revealing out of a blur, the glance pager's blur, the explorer's frosted scrim; without it they only fade, the scrim darker |

The boot script, inlined first in `<head>` by `build.sh` (its hash is in
the CSP), runs a ~2 ms benchmark and writes `data-framebudget` (the tier)
and `data-framebudget-effects` on `<html>` before the first paint. CSS
gates on them next to the reduced-motion rules
(`html[data-framebudget]:not([data-framebudget-effects~='blur']) ...`),
and the classic scripts through `Isla.allows(effect)` and
`Isla.reduced()` (`island/motion.js`), which is also true without
`entrances`. At load the core refines the decision with a warm benchmark,
then its governor steps effects down when frames stutter and remembers
per device what stuttered. `?framebudget-tier=Full|High|Medium|Lite`
forces a tier for the session (`=auto` clears it),
`?framebudget-score=40` simulates a device and `?framebudget` opens the
diagnostics panel.

Sharing is on (`share: true`): a sampled page view (10%, at most once a
week per browser) sends an anonymous report to framebudget.dev, and the
core fetches its calibration from there at most once a day; both are in
the CSP's `connect-src`. Never under Global Privacy Control or Save-Data.
`assets/js/budget/share.js` keeps a visitor's refusal (`islaos-share` in
localStorage, set by the switch on `/privacy`) and passes `share: null`
then. Disclosed on `/privacy`.

## Privacy

`privacy.html` says what the site really does, and must change with it:
the requests a page makes (its own origin, Turnstile's script on every
visit, framebudget.dev, Google Analytics), what `worker/` receives and
stores (the email and its join date in KV, the IP sent to Turnstile's
siteverify, the rate limit's counters), the browser storage keys
(`islaos-coach-seen`, `framebudget`, `islaos-share`, `analytics`), Google
Analytics' `_ga` / `_ga_*` cookies, Cloudflare's NEL failure reports, and
that nothing else runs: no other cookies, no Worker logs. A change to any of
those updates the policy and its date in the same commit. Requests go to
privacy@islaos.org (Cloudflare Email Routing on islaos.org). The waitlist
promise: news about islaOS (the first image, then releases and updates),
every email saying how to stop, and a stop request deleting the address's
`email:<address>` entry from KV.

## Analytics

`assets/js/budget/analytics.js`, imported by `budget.js` so both pages run
it, is Google Analytics 4. Its measurement ID is the `GA_MEASUREMENT_ID`
constant at its top. gtag.js loads on idle after the load event; then come
page views, one event per click on a link or button
(`internal_link_click`, `outbound_link_click`, `button_click`, or the
element's `data-track`, like the waitlist buttons' `waitlist_cta`) with
`link_text`, `link_url`, `link_domain`, `location` (the landmark or
feature section clicked in) and `page_path`, and the waitlist funnel from
`site/waitlist.js` through `window.IslaAnalytics.track`:
`waitlist_submit`, `waitlist_signup` and `waitlist_error` with its
`reason` (`email`, `rate`, `challenge`, `unloaded`, `failed`). Never the
email or any other personal data. Off under Global Privacy Control or
with localStorage `analytics` = `off`, set by the switch on `/privacy`
(which also sets GA's `ga-disable-<ID>` kill switch). Its origins are in
the CSP (see Deploy).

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
plus `challenges.cloudflare.com` for Turnstile's script and frame,
Google Analytics' origins as Google documents them for GA4
(`*.googletagmanager.com`, `*.google-analytics.com`,
`*.analytics.google.com`), the hash of the inline framebudget boot
script, and inline style attributes for the memory chart's widths and
framebudget's panel), HSTS for a year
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
