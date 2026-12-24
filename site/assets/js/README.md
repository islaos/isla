# Scripts

The site's scripts: the theme, the landing page, the docs page, and the device budget and analytics.

The scripts in `core/`, `respiro/` and `docs/` are classic `defer` scripts. The
build joins each folder into one file in the order of the templates' script tags,
and fails on a script that is not strict. `budget/` is an ES module that esbuild
bundles, and `theme.js` loads blocking in `<head>`. No inline `<script>`: the CSP
does not allow it.

- [Build](../../../docs/site/build.md), [Device budget](../../../docs/site/device-budget.md) and [Try it](../../../docs/site/try-it.md).

<!-- pages:start -->

## Small folders

- `budget/`: The device budget, Google Analytics and the visitor's choice about the performance report.
- `core/`: What every page loads: translated strings, copy buttons and the header menus.
- `docs/`: The docs page's tabs and table of contents.
- `respiro/`: The landing page: the pill, the sections and the demo frame.

## Files

- `theme.js`: The theme, before the first paint: ?theme= wins, then the visitor's stored choice, then the system.

<!-- pages:end -->
