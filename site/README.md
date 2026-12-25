# islaOS site

The website of islaOS at https://islaos.org: the landing, apps, releases, docs and privacy pages in 11 languages.

It is a Cloudflare static-assets Worker (`wrangler.jsonc`), with a second Worker
(`redirect/`) that sends www.islaos.org and the old isla.aly.engineer there.
The sources are split into small files; `build.sh` renders and bundles them into
`dist/` (ignored by git), one css and one js file per area, and wrangler uploads
only `dist/`. Its `llms.txt` lists every feature from the shell's
`shell/services/guide/features.js`, wrapped by `registry.sh`, and the build fails
when that registry stops loading. The pages link to the GitHub repository, its
releases and the sponsor page: the repository is meant to be public.

Run it from `site/`, then open http://127.0.0.1:8765/:

```sh
./build.sh && python3 -m http.server 8765 -d dist
```

`nix build .#site` (from the repo root) runs the same build from a clean tree.
Both Workers are deployed by hand with `wrangler deploy` from `site/`, never from
CI: read [Deploy](../docs/site/build/deploy.md) first. The page says the image is on
GitHub Releases, so deploy it only once a release carries one.

- [Sources](../docs/site/build/sources.md): what each page and source file holds.
- [Build](../docs/site/build/build.md) and [Deploy](../docs/site/build/deploy.md).
- [Languages](../docs/site/content/languages.md): the catalogs and how to add one.
- [Features](../docs/site/content/features.md) and [Claims](../docs/site/content/claims.md): what the pages show and promise.
- [Components](../docs/site/design/components.md) and [Motion](../docs/site/design/motion.md): the shared markup, and the tokens every effect uses.
- [Try it](../docs/site/content/try-it.md): the embedded [Storybook](../storybook/README.md) desktop.
- [Device budget](../docs/site/design/device-budget.md), [Analytics](../docs/site/visitor-data/analytics.md) and [Privacy](../docs/site/visitor-data/privacy.md).
- [Waitlist](../docs/site/visitor-data/waitlist.md): the addresses collected earlier.

<!-- pages:start -->

## Modules

- [`art/`](art/README.md): The islaOS artwork and the scripts that make the site's pictures.
- [`assets/`](assets/README.md): The static files of the site: its stylesheet, scripts, pictures, icons and font.
- [`partials/`](partials/README.md): The HTML pieces that the page templates share.

## Small folders

- `i18n/`: The translated strings, one folder per language.
- `lib/`: The build's parts: bundling, page rendering, translation checks and the apps and releases lists.
- `llms/`: The prose of `llms.txt` and the script that writes it with the feature list.
- `pages/`: The templates of the apps and releases pages, and the release data.
- `redirect/`: The second Worker, which redirects the other domains to islaos.org.

## Files

- `build.sh`: Bundles and renders the site (landing, docs, privacy, apps, releases; 11 languages) into dist/, one css and one js file per area.
- `registry-check.js`: Loads the generated registry the way llms.js does and fails the build when it breaks: a syntax error, a missing export, an empty list, a feature whose glyph has no code point.
- `registry.sh`: Writes llms/registry.js, the shell's feature registry that llms.txt lists, from main's own files.

<!-- pages:end -->
