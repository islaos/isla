# Stylesheet

The site's one stylesheet, split into files that `respiro.css` imports in cascade order.

The order of the `@import` lines is the cascade, so add a new file there in its
place. The pages' CSP allows style attributes but no inline `<style>`.

<!-- pages:start -->

## Modules

- [`respiro/`](respiro/README.md): The parts of the stylesheet, grouped by what they style.

## Files

- `respiro.css`: The site's one stylesheet, for every page (partials/head.html). build.sh bundles the imports in order.

<!-- pages:end -->
