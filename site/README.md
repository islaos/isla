# islaOS landing page

The site at https://islaos.org for islaOS: NixOS, Hyprland and Isla, the
Quickshell desktop, as one system. The project is below 1.0; its images
are on GitHub Releases. The repo is MIT and will be public; the pages already link to
GitHub: the repo, the releases and the sponsor page. The site has five pages (the landing page,
`/apps/`, `/releases/`, `/docs/` and `/privacy/`), each in 11 languages (see Languages). Static
files: the repo keeps them split into small sources, and `build.sh`
bundles and renders them into `dist/` for deploy. The "Try it" frame embeds
our own design site. The privacy policy links to the policies of the
services the site uses (Cloudflare, framebudget and Google Analytics). The
copy names no person.

Names: islaOS is the system (the image, the title), Isla the desktop (every
feature, in the present tense). Product terms follow `docs/terms.md` at the
repo root.

All paths below are relative to `site/`.

- `pages/apps.html`: every app and feature, the beta ones and the original look. Its
  full feature list is built from the shell's registry (`lib/features.js`,
  with the site string of each id in `lib/feature-strings.js`; a feature
  without one shows its English name).
- `pages/releases.html` and `pages/releases.json`: the versions page. A release is one
  entry of `pages/releases.json` (`version`, `date` as `YYYY-MM`, `status`, `title`,
  `arch`, `sizeGiB`, `parts`, `art` in `art/release/`, and `highlights` and
  `limits` as string keys of `i18n/<lang>/releases.json`); `lib/releases.js`
  renders it. `status` is `soon` (no download button) or `published` (links
  `releases/tag/v<version>` on GitHub).
- `index.html`, `docs.html`, `privacy.html`: page templates. Text is
  `{{key}}` and shared pieces are `{{>partial}}` (see Languages). `index.html`
  is the landing ("Respiro"): a painted horizon behind the hero, the live
  pill fixed at the top edge, the tagline, the features (see Features), a
  live demo desktop ("Try it", see below), what islaOS is made of, how
  the apps run (`partials/apps.html`), the patched engine and its numbers
  (`partials/engine.html`), configuration (`partials/configure.html`),
  the install paths, and the outro. The pill follows the section
  in view (each section's `data-pill`). `docs.html` is the documentation: a
  sticky table of contents beside the sections.
- `partials/`: head (meta, hreflang), sprite, header, language picker, footer,
  and the features section's chapters (`features/`, subfolders included:
  a partial's name is its path, like `{{>features/pill}}`).
- `i18n/`: the strings, one folder per language (see Languages).
- `assets/css/respiro.css`: the one stylesheet entry, `@import`s of its
  partials in `assets/css/respiro/` in cascade order (`tokens.css` holds
  the font, the brand colors and the light and dark themes).
- `assets/js/respiro/`: the page's classic `defer` scripts, in tag order:
  `views.js` (the pill's views and `window.Respiro`), `island.js` (the pill,
  with `island/spring.js` and `island/contours.js`), `peek.js` (what the fixed
  pill shows), `page.js` (layout), `sections.js` (the memory bars, with `sections/demos.js`,
  which loads the features' demos,
  `sections/plot.js`, `sections/apps.js` (the engine switch),
  `sections/lanes.js` (the frame rate lanes) and `sections/configure.js`
  (the option lines)), `try.js` (the demo frame, see Try it)
  and `docs/toc.js` for the docs page; `core/` holds the scripts every page
  loads: i18n, the motion budget, code blocks, language, header, segmented
  control, tabs and scroll reveal. `pages/` is shared by docs, apps and
  releases (find in closed tabs, the section being read, the apps filter);
  `docs/` holds the contents, the keybindings filter and the heading links.
  `core/nav.js` fits the header in every language: links that do not fit beside
  the brand and the pill move into a "More" menu, in `data-fold` order
  (`partials/header.html`); `page.js` sends it the pill's width (`isla:pill`).
- `assets/js/theme.js`: loaded blocking in each page's `<head>`, not an
  area. It sets `data-theme` before the first paint (`?theme=light|dark`,
  then the visitor's choice in localStorage `islaos-theme`, else Auto, which
  follows the device live), preloads the hero picture for that theme, and
  wires the header's Auto / Light / Dark control. `assets/js/transitions.js`,
  blocking too, guards the page-to-page view transitions.
- `assets/img/respiro/`: the art as WebP, 2x and 1x. `horizon-*` is the
  hero (the 3061x1162 window at +0+150 of the painted canvas) and
  `aerial-*-isle-*` the outro (the 1600x640 window at +730+191 of the
  aerial canvas). Light and dark are cut from the same window of their
  canvases, so they line up exactly; both sit in the markup with
  `.on-light` / `.on-dark` and CSS shows the one for the theme.
- `assets/img/respiro/try-light-1200.webp`, `try-dark-1200.webp`: posters of the demo desktop (screenshots of the Storybook story at 1200x720, taken a couple of seconds after load, before the first message). Retake them when the story's look changes.
- `privacy.html`: the privacy policy at `/privacy` (see Privacy), styled
  by `assets/css/respiro/privacy.css`, linked from the footer.
- `assets/img/icons/`: tiles from the Isla icon theme (the pill's message
  state uses `slack.svg`).
- `assets/img/logo/`: the mark and the islaOS lockups
  (`islaos/lockup-light.svg` for the light theme, `lockup-dark.svg` for
  the dark one), drawn from Heros by `art/islaos_wordmark.py`.
- `assets/favicon/`: favicons, touch and manifest icons and
  `site.webmanifest`; build.sh also copies `favicon.ico` to the site root.
- `assets/fonts/instrument-sans.woff2`: the page's one font, with its
  license. Code uses the system monospace stack.
- `art/`: exported artwork: the OG image `art/og-1200x630.png` and the
  rest of the social and logo exports. `art/render.sh` re-renders every
  PNG from its source in `art/src/` with headless Chrome.
  Release art: set `VERSION` in `art/src/release/release.js`, then `./art/render.sh release`.
- `build.sh`: bundles the page into `dist/` (see below); `registry.sh`
  writes the feature registry `llms.txt` is built from.
- `package.json`, `package-lock.json`: framebudget, the page's one npm
  dependency, inlined and bundled by the build (see Device budget).
- `assets/js/budget/`: the device budget and analytics (see Device budget).
- `lib/`: the build's parts: `bundle.sh` (bundling), `render.js` (renders
  the templates into pages, the sitemap and robots.txt), `strings.js` (loads
  and validates the locale files).
- `redirect/`: the second Worker, which sends `www.islaos.org` and the old
  `isla.aly.engineer` to `https://islaos.org` (see Deploy).

Every script under `assets/js/<area>/` is strict (`'use strict';` first,
or inside a function wrapping the file). Add a partial to `respiro.css`
and a script tag next to the other `respiro/` tags; the build picks both
up from there. No inline `<script>` or `<style>`: the CSP allows style
attributes only.

## Languages

Eleven languages, listed in `i18n/langs.json`: English (the default, served
at `/`), zh-cn, hi, es, fr, ar (right to left), pt-br, ru, ja, de and ko
(each under `/<code>/`, for example `/ja/docs/`). Strings live in
`i18n/<code>/{common,landing,docs,privacy,apps,releases,app}.json`, flat key to string;
English is the source. `lib/strings.js` fails the build when a language lacks
a file or key, has one more, changes a `{placeholder}` or an HTML tag of a
string, or contains an en or em dash. `lib/render.js` fills each template per
language and writes the pages, `<html lang dir>`, hreflang links, a language
picker in the header, `sitemap.xml` (every page with its alternates) and
`robots.txt`. Strings the scripts need (`app.json`, the copy button, the
theme button) ship in a `<script type="application/json" id="i18n">` block
that `core/i18n.js` reads into `window.I18N`. Product terms follow
`docs/terms.md`. `llms.txt` stays in English. In right-to-left languages
`lib/bidi.js` wraps Latin words and numbers in directional isolates at build
time, so strings need no marks of their own.

To add a language: copy `i18n/en/` to `i18n/<code>/`, translate, and add it to
`langs.json` (with a native name and a font stack in `core/i18n.css` if it
needs one). To change a string: edit English first, then every language.

## Features

`#features` shows the product in chapters by what a person wants to do, then
an index of every feature without a picture, with its shortcuts. Claim only
what `shell/services/guide/feature-list.js` has, and put a new feature in
the index or give it a picture.

- A picture of a panel is the island alone, cut out with alpha from a
  Storybook story in both themes
  (`assets/img/features/<chapter>/<name>-<theme>.webp`), hanging from the
  top of a screen whose wallpaper is the hero's painted sea. Retake them
  with `art/shots/shots.sh` (the stories are listed in `art/shots/shots.list`)
  after `npm run build` in `storybook/`, with its `dist/` served on port 8816.
  Set `width` and `height` in the partial to half the picture's size.
- The window switcher, the workspace overview, Capture, Annotate, Mail and
  the wallpaper page are pictures of the real shell, running in
  `isla-sandbox` with invented windows (`art/shots/desk/`) and the mail
  fixtures. Retake them with `art/shots/shell.sh`, which starts and stops its
  own sandbox. The shell's words in them are English.
- Five pieces of the features are interactive: the pill explorer, the reply in
  the pill, the launcher, the window switcher and Capture. Their markup is in
  `partials/demos/`, their styles in `sections/demos/`, and each script is its
  own file in `assets/js/demos/`, loaded only when the piece nears the view
  (`sections/demos.js`). Without JavaScript the pictures show instead. They
  follow `shell/services/guide/feature-list.js`: change them with the shell.
- Below 600px a wide window is drawn larger and cut at one side (`wide` with
  `pan-start`, `pan-mid` or `pan-end`), and a whole-screen picture around its
  middle (`zoom` and `cap`, in `features/screens.css`).

## Motion

Tokens are in `assets/css/respiro/motion/tokens.css`; never write a curve or a
duration by hand. Enter with `--ease-out`, move on screen with
`--ease-in-out`, never ease in. Press 120 ms, colour 150 ms, UI 220 ms, panels
280 ms. Only `transform` and `opacity` (the segmented pill's `clip-path` and
the tabs' height are the two exceptions). Keyboard actions do not animate.
Every effect works with `entrances` off and under reduced motion.

## Components

|Use|Markup|
|---|---|
|Code block|`<pre data-code="nix\|sh" id="c-x">` escaped source `</pre>`; `data-name="flake.nix"` names the file, `data-mark="2,4-6"` highlights lines, `data-wrap` wraps them. `lib/code.js` builds it, `lib/highlight.js` colours it|
|Inline code, keys|`<code>`, `<kbd>`|
|Segmented control|a `.seg[data-seg]` of buttons (`aria-pressed` or `aria-selected`) or radio labels|
|Tabs|`.tabs[data-tabs="name"]` with a `.seg[data-seg][role=tablist][hidden]`, then `.tab-panels` holding the `role=tabpanel`s; each tab has `data-tab` and `data-quiet`|
|Scroll reveal|`data-reveal` on a picture or card group, never on headings or prose|

## Run locally

From `site/`:

```sh
./build.sh && python3 -m http.server 8765 -d dist    # http://127.0.0.1:8765/
```

The templates carry `{{keys}}`, so the page needs the build to render. Build,
then serve `dist/`:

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
- every page in every language (`render.js`): the templates with the area's
  run of script tags replaced in place by one tag for its bundle, and
  framebudget's boot script inlined at the `<!-- framebudget: ... -->`
  marker, first in `<head>` (see Device budget); plus `sitemap.xml` and
  `robots.txt`.
- `assets/js/theme.js` as it is.
- `assets/js/budget/`: `budget.js` bundled by esbuild as an ES module
  with framebudget's core, and its diagnostics panel as a chunk the core
  loads only on `?framebudget`.
- Instrument Sans with its license, `assets/img/`, `assets/favicon/`,
  `favicon.ico` and the exported artwork in `art/`.
- `_headers`, the security headers (see Deploy).
- `llms.txt`, for AI agents asked about Isla: `llms/llms.md` (the prose:
  what Isla and islaOS are, how to answer, the pages) with every feature of the registry written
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

## Claims to keep true

Telegram and YouTube Music are beta wherever the site names them as features
(`lib/features.js` and `llms/llms.js` tag them too). `modules.isla.apps.<name>.restyle`
(the original look) is claimed on the landing page, `/apps/`, `/docs/` and
llms.txt. `/releases/` states what each image supports: keep its highlights and
limits true to the file that is published. Arch Linux is shown as coming, with
no date.

The apps and engine sections state facts of the shell: the four web apps
shown and their addresses (`shell/apps/`; YouTube Music is only named as
beta), and the numbers of `docs/qt.md`, each
with its condition. The configuration sample is the `modules.isla` options
contract (`apps`, `keybinds`, `settings`). Change them when the code does.
The frame lanes are slowed 8 times so a 60 Hz screen stays honest; they
loop only with `entrances` and `shimmer`, and show still marks otherwise.

## Device budget

[framebudget](https://framebudget.dev) (`framebudget` on npm, pinned by
`package-lock.json`) decides per device which effects the page can afford;
`assets/js/budget/budget.js` lists them in its header. All three are from
the library's default registry:

| Effect | Here |
|---|---|
| `entrances` | the page's motion: the pill's springs and state changes, smooth scrolling, every transition and animation; without it the page moves as under reduced motion and holds still |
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
the requests a page makes (its own origin, framebudget.dev, Google
Analytics, the demo frame from design.islaos.org), the browser storage keys
(`islaos-theme`, `framebudget`, `islaos-share`, `analytics`), Google
Analytics' `_ga` / `_ga_*` cookies, Cloudflare's NEL failure reports, and
that nothing else runs: no other cookies, no Worker logs. A change to any of
those updates the policy and its date in the same commit. Requests go to
privacy@islaos.org (Cloudflare Email Routing on islaos.org). The page also
says the closed waitlist's addresses stay in Workers KV until their owner
asks for removal.

## Analytics

`assets/js/budget/analytics.js`, imported by `budget.js` so both pages run
it, is Google Analytics 4. Its measurement ID is the `GA_MEASUREMENT_ID`
constant at its top. gtag.js loads on idle after the load event; then come
page views, one event per click on a link or button
(`internal_link_click`, `outbound_link_click`, `button_click`, or the
element's `data-track`, like the download button's `download_cta`) with
`link_text`, `link_url`, `link_domain`, `location` (the landmark or
feature section clicked in) and `page_path`. Then the events of use:
`section_view` (`section`, once each, the landing page, `reach.js`),
`code_copy` (`block`, the block's id, never its text), `tab_select`
(`tab_group`, `tab`), `demo_start` (the Try it button), `demo_piece` (`piece`, the first use of a
feature demo or of the configuration switches) and `demo_use`
(first click into the demo), `theme_select` (`theme`) and `language_select`
(`language`). Interest in the release is `download_cta`, `releases_cta` and
`download_release`. A control with `data-quiet` sends no click event of its
own. Never any personal data. Off under Global Privacy Control or
with localStorage `analytics` = `off`, set by the switch on `/privacy`
(which also sets GA's `ga-disable-<ID>` kill switch). Its origins are in
the CSP (see Deploy).

## Waitlist (removed)

The email waitlist and its Worker are gone, and the page points to GitHub
Releases. The addresses collected earlier stay in the `WAITLIST`
Workers KV namespace (Cloudflare account of the site) and can be read with
wrangler, dropping `--remote` for the local one:

```sh
wrangler kv key list --binding WAITLIST --remote
wrangler kv key get --binding WAITLIST --remote 'email:someone@example.com'
```

The binding is no longer in `wrangler.jsonc`, so pass the namespace id with
`--namespace-id` (see `wrangler kv namespace list`) instead of `--binding`.
A removal request deletes the address's `email:<address>` entry.

## Deploy

Two Workers, both configured in `site/`, both deployed by hand:

- **`isla-site`** (`wrangler.jsonc`): the static assets of `dist/` on the custom
  domain `islaos.org`, with no Worker code. Its `build.command` runs `./build.sh`, so every wrangler command
  that uploads builds `dist/` first from the working tree.
- **`isla-redirect`** (`redirect/wrangler.jsonc`, `redirect/worker.js`): owns
  `www.islaos.org` and the old `isla.aly.engineer`, and answers every
  request on them with a 301 to the same path and query on
  `https://islaos.org`. Old links keep working. Keeping those hosts off `isla-site` is what
  lets `islaos.org` skip the Worker for assets.

`build.sh` writes `dist/_headers`, which Cloudflare's static assets send on
every page and asset: a Content Security Policy (the page's own origin,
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
leave `isla.aly.engineer` with `isla-redirect`.

Wrangler writes its cache to `site/.wrangler/`, ignored by the repo's
`.gitignore`; it is outside `dist/`, so it is never uploaded.
