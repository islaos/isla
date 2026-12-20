# islaOS landing page

The page at https://islaos.org for islaOS: NixOS, Hyprland and Isla, the
Quickshell desktop, as one system. The installable image does not exist
yet: everything the page shows working is the Isla desktop, which runs
today, and anything that needs the image carries a "Coming" mark. The
waitlist is for news about islaOS, starting with the first image. Static
files: the repo keeps them split into small sources, and `build.sh`
bundles them for deploy. The page is promotional: it links to nothing
outside itself (the "Try it" frame embeds our own design site, with no link to it). The one exception is the privacy policy, `privacy.html`,
which links to the policies of the services the site uses (Cloudflare
Turnstile, framebudget and Google Analytics) and nothing else. The Isla
repo is private, so no page may ever link to code, the repo or GitHub,
and the copy names no person.

Names: islaOS is the system (the image, the waitlist, the title), Isla the
desktop (every feature, in the present tense).

All paths below are relative to `site/`.

- `index.html`: the page ("Respiro"). A painted horizon behind the hero,
  the live pill fixed at the top edge, then what islaOS is made of, a day
  with the island, a live demo desktop ("Try it", see below), the features as Isla's launcher, the numbers, the two
  install paths, and the outro with the island seen from above. The pill
  follows the section in view (each section's `data-pill`).
- `assets/css/respiro.css`: the one stylesheet entry, `@import`s of its
  partials in `assets/css/respiro/` in cascade order (`tokens.css` holds
  the font, the brand colors and the light and dark themes).
- `assets/js/respiro/`: the page's classic `defer` scripts, in tag order:
  `views.js` (the pill's views and `window.Respiro`), `island.js` (the pill,
  with `island/spring.js` and `island/contours.js`), `page.js` (layout and the
  section watcher, with `page/day.js` for the day), `sections.js` (the
  tagline, the memory bars and the copy button, with `sections/launcher.js`
  and `sections/plot.js`), `try.js` (the demo frame, see Try it) and
  `waitlist.js` (both forms, with `waitlist/turnstile.js`).
- `assets/js/theme.js`: loaded blocking in each page's `<head>`, not an
  area. It sets `data-theme` before the first paint (`?theme=light|dark`,
  then localStorage `isla-theme`, then the system), preloads the hero
  picture for that theme, and wires the header's theme button.
- `assets/img/respiro/`: the art as WebP, 2x and 1x. `horizon-*` is the
  hero (the 3061x1162 window at +0+150 of the painted canvas) and
  `aerial-*-isle-*` the outro (the 1600x640 window at +730+191 of the
  aerial canvas). Light and dark are cut from the same window of their
  canvases, so they line up exactly; both sit in the markup with
  `.on-light` / `.on-dark` and CSS shows the one for the theme.
- `assets/img/respiro/try-light-1200.webp`, `try-dark-1200.webp`: posters of the demo desktop (screenshots of the Storybook story at 1200x720, taken a couple of seconds after load, before the first message). Retake them when the story's look changes.
- `privacy.html`: the privacy policy at `/privacy` (see Privacy), styled
  by `assets/css/respiro/privacy.css`, linked from the footer and from the
  line under each waitlist form.
- `assets/img/icons/`: tiles from the Isla icon theme (the pill's message
  state uses `slack.svg`).
- `assets/img/logo/`: the mark and the islaOS wordmark and lockups
  (`islaos/lockup-light.svg` for the light theme, `lockup-dark.svg` for
  the dark one), drawn from Heros by `art/islaos_wordmark.py`.
- `assets/favicon/`: favicons, touch and manifest icons and
  `site.webmanifest`; `favicon.ico` is also at the site root.
- `assets/fonts/instrument-sans.woff2`: the page's one font, with its
  license. Code uses the system monospace stack.
- `art/`: exported artwork: the OG image `art/og-1200x630.png` and the
  rest of the social and logo exports. `art/render.sh` re-renders every
  PNG from its source in `art/src/` with headless Chrome.
- `build.sh`: bundles the page into `dist/` (see below); `registry.sh`
  writes the feature registry `llms.txt` is built from.
- `package.json`, `package-lock.json`: framebudget, the page's one npm
  dependency, inlined and bundled by the build (see Device budget).
- `assets/js/budget/`: the device budget and analytics (see Device budget).
- `worker/waitlist.js`: the site's only server code (see Waitlist).
- `redirect/`: the second Worker, which sends `www.islaos.org` and the old
  `isla.aly.engineer` to `https://islaos.org` (see Deploy).

Every script under `assets/js/<area>/` is strict (`'use strict';` first,
or inside a function wrapping the file). Add a partial to `respiro.css`
and a script tag next to the other `respiro/` tags; the build picks both
up from there. No inline `<script>` or `<style>`: the CSP allows style
attributes only.

## Run locally

From `site/`:

```sh
python3 -m http.server 8765    # then open http://127.0.0.1:8765/
```

This serves the split sources, one request per partial and script,
without the device budget: its boot script is inlined only by the build,
so every effect runs. The forms need the Worker (see Waitlist).

## Build

`./build.sh` writes `dist/` (ignored by git), what the deploy uploads. It
first installs `package-lock.json` with `npm ci` when `node_modules/` is
missing or older than the lockfile, then writes the feature registry
(`registry.sh`, from the shell's `shell/services/guide/features.js`) and
loads it with node (`registry-check.js`); a registry that no longer loads
fails the build. Then it writes:

- `assets/css/respiro.css`: the entry with its `@import`s inlined in order
  by esbuild, and its `url()`s rebased onto the font copied next to it.
- `assets/js/respiro.js`: the area's scripts joined in the order of their
  tags in `index.html`, under one `'use strict'` (every part is strict
  already; the build fails on one that is not).
- `index.html`, with the area's run of script tags replaced in place by
  one tag for its bundle, and framebudget's boot script inlined at the
  `<!-- framebudget: ... -->` marker, first in `<head>` (see Device
  budget); `privacy.html` likewise.
- `assets/js/theme.js` as it is.
- `assets/js/budget/`: `budget.js` bundled by esbuild as an ES module
  with framebudget's core, and its diagnostics panel as a chunk the core
  loads only on `?framebudget`.
- Instrument Sans with its license, `assets/img/`, `assets/favicon/`,
  `favicon.ico` and the exported artwork in `art/`.
- `_headers`, the security headers (see Deploy).
- `llms.txt`, for AI agents asked about Isla: `llms/llms.md` (the prose:
  what Isla and islaOS are, what runs today and what is coming, how to
  answer, the page's sections) with every feature of the registry written
  in at its `<!-- features -->` marker by `llms/llms.js`, so a feature
  added to Isla reaches it with no edit. Change the prose when the page's
  claims change. The page links it from the footer and a `rel="alternate"`
  link in `<head>`; only `dist/` has it.

It takes esbuild and node (and npm, when it has to install) from `PATH`,
or else from the flake's pinned nixpkgs through `nix shell`. `nix build
.#site` (from the repo root) runs the same script in a clean build, over a
source rooted at the repo so the shell's `features.js` and `Glyphs.qml`
are in it; `nix flake check` builds it too. To preview the deployed page:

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
| `entrances` | the page's motion: the pill's springs and state changes, the tagline's reveal, smooth scrolling, every transition and animation; without it the page moves as under reduced motion and holds still, the tagline lit |
| `shimmer` | the loops that run on their own, like the music wave in the pill; without it they hold still |
| `blur` | the pill's content revealing out of a blur; without it it only fades |

The boot script, inlined first in `<head>` by `build.sh` (its hash is in
the CSP), runs a ~2 ms benchmark and writes `data-framebudget` (the tier)
and `data-framebudget-effects` on `<html>` before the first paint. CSS
gates on them next to the reduced-motion rules
(`html[data-framebudget]:not([data-framebudget-effects~='blur']) ...`),
(`assets/css/respiro/motion.css`), and the classic scripts through
`Respiro.allows(effect)` and `Respiro.still()` (`respiro/island.js`),
which is also true without `entrances`. At load the core refines the decision with a warm benchmark,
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

## Try it

The `#try` section embeds the Storybook story `Playground/Demo` (id `playground-demo--demo`) from `storybook/`: the real Isla island over a painted wallpaper, with a hint bar instead of the developer panel. A story, not a copy bundled into `site/`: the island code stays in one place, the story is built and tested with the design system, and the page only pays for it when a visitor gets there.

- `assets/js/respiro/try.js` creates the frame only when the stage comes within 600px of the viewport (or on the Try it click when the browser asks to save data), so the design system's bundle loads for nobody who does not scroll there. It scales a 1200x720 desk to the 5:3 stage with a transform, shows a spinner until the story posts `{type:'isla-demo-ready'}` and offers "Try again" after 20 s without it. Posters (light and dark) stand in until then.
- Messages: the story posts `isla-demo-ready` to its parent; the page answers with `{type:'isla-theme', theme}` (on ready and on every `data-theme` change). The page checks `event.origin` and `event.source` against the frame; the story accepts only its parent, from `https://islaos.org` or `localhost` / `127.0.0.1` on any port. Nothing sensitive crosses.
- Keyboard: the frame only gets keys after a click in it (a click on Try it focuses it for the visitor). The hint bar says "Click the desktop to use the keys" while the frame is not focused. Fullscreen (`requestFullscreen` on the stage, hidden where unsupported) asks for `navigator.keyboard.lock(['Escape'])` so Esc keeps stepping back inside Isla; the Exit button always leaves.
- Below 900px wide (phones, small tablets) the stage stays a poster and a note says to open the page on a computer; no frame is created, and the page does not scroll sideways.
- The frame is `sandbox="allow-scripts allow-same-origin"` with `referrerpolicy="no-referrer"`.
- The embed origin is `https://design.islaos.org`; on `localhost` / `127.0.0.1` it is `http://<host>:8816`. Test locally: in `storybook/` run `npm run build`, serve `dist/` with `python3 -m http.server 8816 -d dist`, build and serve the site on any other port.
- CSP: `build.sh` allows `frame-src https://design.islaos.org`. Storybook's `public/_headers` sets `Content-Security-Policy: frame-ancestors 'self' https://islaos.org` in place of `X-Frame-Options: SAMEORIGIN` (the old header would block the embed).
- Deploy order: deploy `storybook/` (design.islaos.org) first, since the page embeds a story id and a framing policy that only exist after that deploy; then deploy the site. Until then the stage shows its poster and, after 20 s, "Try again".

## Privacy

`privacy.html` says what the site really does, and must change with it:
the requests a page makes (its own origin, Turnstile's script on every
visit, framebudget.dev, Google Analytics, the demo frame from design.islaos.org), what `worker/` receives and
stores (the email and its join date in KV, the IP sent to Turnstile's
siteverify, the rate limit's counters), the browser storage keys
(`isla-theme`, `framebudget`, `islaos-share`, `analytics`), Google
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
`respiro/waitlist.js` through `window.IslaAnalytics.track`:
`waitlist_submit`, `waitlist_signup` and `waitlist_error` with its
`reason` (`email`, `rate`, `challenge`, `unloaded`, `failed`). Never the
email or any other personal data. Off under Global Privacy Control or
with localStorage `analytics` = `off`, set by the switch on `/privacy`
(which also sets GA's `ga-disable-<ID>` kill switch). Its origins are in
the CSP (see Deploy).

## Waitlist

Two email forms, one in the hero and one in the outro (`#waitlist`), both
real (`assets/js/respiro/waitlist.js`, every `form[data-waitlist]`); the
header button scrolls to the outro form and focuses it, and a joined
address shows briefly in the pill. Each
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
keeps the first. The Turnstile widget ("isla waitlist", site key in
`respiro/waitlist.js`) accepts `islaos.org` (and still `isla.aly.engineer`,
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
script, and inline style attributes for the memory bars' widths and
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
