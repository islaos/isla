# Partials

The HTML pieces that the page templates share.

A template includes one with `{{>name}}`, where the name is its path without
`.html`, such as `{{>features/pill}}`. Their text is `{{key}}` placeholders, filled
per language: see [Languages](../../docs/site/content/languages.md).

<!-- pages:start -->

## Small folders

- `apps/`: The profile columns of the web apps diagram.
- `configure/`: The app list of the configuration section.
- `demos/`: The markup of the interactive feature demos.
- `engine/`: The frame rate lanes and the patches of the engine section.
- `features/`: The chapters of the features section and its index.

<!-- pages:end -->
