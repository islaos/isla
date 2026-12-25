# Site build

How to run the site locally and what `build.sh` writes, with paths relative to `site/`.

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
  marker, first in `<head>` (see [Device budget](../design/device-budget.md)); plus `sitemap.xml` and
  `robots.txt`.
- `assets/js/theme.js` as it is.
- `assets/js/budget/`: `budget.js` bundled by esbuild as an ES module
  with framebudget's core, and its diagnostics panel as a chunk the core
  loads only on `?framebudget`.
- Instrument Sans with its license, `assets/img/`, `assets/favicon/`,
  `favicon.ico` and the exported artwork in `art/`.
- `_headers`, the security headers (see [Deploy](deploy.md)).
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
