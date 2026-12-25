# Scripts

The site's scripts: the theme, the landing page, the docs page, and the device budget and analytics.

The scripts in `core/`, `respiro/` and `docs/` are classic `defer` scripts. The
build joins each folder into one file in the order of the templates' script tags,
and fails on a script that is not strict. `budget/` is an ES module that esbuild
bundles, `theme.js` and `transitions.js` load blocking in `<head>`, and each file in
`demos/` loads on its own when its demo nears the view. No inline `<script>`: the CSP
does not allow it.

- [Build](../../../docs/site/build/build.md), [Device budget](../../../docs/site/design/device-budget.md) and [Try it](../../../docs/site/content/try-it.md).

<!-- pages:start -->

## Small folders

- `budget/`: The device budget, Google Analytics and the visitor's choice about the performance report.
- `core/`: What every page loads: translated strings, copy buttons and the header menus.
- `demos/`: One script per interactive feature demo, each loaded when its demo nears the view.
- `docs/`: The docs page's tabs and table of contents.
- `pages/`: What the docs, apps and releases pages share: finding text in closed tabs, the section being read and the apps filter.
- `respiro/`: The landing page: the pill, the sections and the demo frame.

## Files

- `theme.js`: The theme, before the first paint: ?theme= wins, then the visitor's choice, else Auto, which follows the device, live.
- `transitions.js`: Page-to-page view transitions, loaded blocking in <head> (before the first render, so `pagereveal` is heard).

<!-- pages:end -->
