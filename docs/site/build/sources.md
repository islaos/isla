# Site sources

What each page and source file of islaos.org holds, with paths relative to `site/`.

The site at https://islaos.org for islaOS: NixOS, Hyprland and Isla, the
Quickshell desktop, as one system. The project is below 1.0; its images
are on `download.islaos.org`. The repo is MIT and public; the pages link to
GitHub: the repo, the releases and the sponsor page. The site has five pages (the landing page,
`/apps/`, `/releases/`, `/docs/` and `/privacy/`), each in 11 languages (see [Languages](../content/languages.md)). Static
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
  `arch`, `sizeGiB`, `art` in `art/release/`, and `highlights` and
  `limits` as string keys of `i18n/<lang>/releases.json`); `lib/releases.js`
  renders it. `status` is `soon` (no download button) or `published` (links the
  ISO at `https://download.islaos.org/<version>/`).
- `index.html`, `docs.html`, `privacy.html`: page templates. Text is
  `{{key}}` and shared pieces are `{{>partial}}` (see [Languages](../content/languages.md)). `index.html`
  is the landing ("Respiro"): a painted horizon behind the hero, the live
  pill fixed at the top edge, the tagline, the features (see [Features](../content/features.md)), a
  live demo desktop ("Try it", see [Try it](../content/try-it.md)), what islaOS is made of, how
  the apps run (`partials/apps.html`), the patched engine and its numbers
  (`partials/engine.html`), configuration (`partials/configure.html`),
  the install paths, the feedback band (`partials/feedback.html`), and the outro. The pill follows the section
  in view (each section's `data-pill`). `docs.html` is the documentation: a
  sticky table of contents beside the sections.
- `partials/`: head (meta, hreflang), sprite, header, language picker, footer,
  and the features section's chapters (`features/`, subfolders included:
  a partial's name is its path, like `{{>features/pill}}`).
- `i18n/`: the strings, one folder per language (see [Languages](../content/languages.md)).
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
  (the option lines)), `try.js` (the demo frame, see [Try it](../content/try-it.md))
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
- `privacy.html`: the privacy policy at `/privacy` (see [Privacy](../visitor-data/privacy.md)), styled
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
- `build.sh`: bundles the page into `dist/` (see [Build](build.md)); `registry.sh`
  writes the feature registry `llms.txt` is built from.
- `package.json`, `package-lock.json`: framebudget, the page's one npm
  dependency, inlined and bundled by the build (see [Device budget](../design/device-budget.md)).
- `assets/js/budget/`: the device budget and analytics (see [Device budget](../design/device-budget.md)).
- `lib/`: the build's parts: `bundle.sh` (bundling), `render.js` (renders
  the templates into pages, the sitemap and robots.txt), `strings.js` (loads
  and validates the locale files), `links.js` (the GitHub
  addresses the templates link).
- `redirect/`: the second Worker, which sends `www.islaos.org` and the old
  `isla.aly.engineer` to `https://islaos.org` (see [Deploy](deploy.md)).

Every script under `assets/js/<area>/` is strict (`'use strict';` first,
or inside a function wrapping the file). Add a partial to `respiro.css`
and a script tag next to the other `respiro/` tags; the build picks both
up from there. No inline `<script>` or `<style>`: the CSP allows style
attributes only.
