# Nix

The flake's parts: packages, apps, checks and the environment of the UI tests.

`flake.nix` imports these files. It builds for `x86_64-linux` only and has these outputs:

- `homeManagerModules.default` and `nixosModules.default`: [`modules`](../modules/README.md).
- `nixosConfigurations.islaos-live`, `islaos-vm` and `islaos`: [islaOS](../modules/islaos/README.md). Its ISO and VM are also packages.
- `packages`: the helpers in `packages/`, `isla-sandbox`, `quality`, `site` (the landing page), `storybook` (static files) and `coverage-data`.
- `apps`: `isla-sandbox`, `islaos-vm`, `i18n-update`, `quality`, `quality-fast` (no qmllint, no clippy), `ui-check`, `storybook-check`, and `ci-ui-check` and `ci-storybook-check` for CI.
- `checks`: the pre-commit hook, the builds of `site` and `storybook`, the tests of tools and packages, `binds`, `i18n`, `features-guide`, `monitors-layout`, the `isla-native` tests, the wallpaper player's fuzz pass, the Isla Files sandbox tests and `coverage`.
- `devShells.default` installs the pre-commit hook. `formatter` is `nixfmt-tree`.

There are two nixpkgs pins. `nixpkgs-isla` is Isla's own Qt: `quickshell-webengine`, `qtwebengine`, `qtimageformats`, `isla-motion`, `isla-native`, `isla-wallpaper-player` and `web-dictionaries` build on it. The rest build on `nixpkgs`, which a consumer can override. Moving the Qt pin rebuilds QtWebEngine for hours, so see [`docs/qt.md`](../docs/qt.md) first.

<!-- pages:start -->

## Small folders

- `checks/`: Checks grouped by subject, apart from `checks.nix`.

## Files

- `apps.nix`: Isla's `nix run` apps for one system: sandbox, quality, i18n-update, ui-check, storybook-check.
- `checks.nix`: Isla's quick checks for one system: the pre-commit hook and the tests of scripts, tools and shell data.
- `coverage.nix`: Line coverage of every suite, one lcov file per component: building `coverage-data` runs the tests, checks.coverage compares it with tools/coverage/floors.json.
- `formatter.nix`: `nix fmt`: one command for every language that has a formatter; the quality gate checks the same ones.
- `native-checks.nix`: Isla's heavier checks for one system: the native QML modules' tests and the crates' sandboxed runs.
- `packages.nix`: Isla's packages for one system: apps' runtimes, the Qt scope, islaOS images and the quality gates.
- `ui-env.nix`: The UI checks' environment in CI: Quickshell on the stock QtWebEngine (from the public binary cache, never the patched one) and what the quickshell service gets on a desktop.
- `ui-fonts.nix`: The fonts.conf of the UI checks. makeFontsConf alone reads the machine's and the user's fonts and settings, so a runner would render unlike the desktop that shot the goldens (Ubuntu turns subpixel RGB on).
- `ui-node.nix`: Node flags for the UI checks, so that process.exit() cannot hang.
- `ui-path.nix`: The PATH of the UI checks' sandbox: what the quickshell service gets on a desktop (modules/home.nix) and what isla-sandbox itself runs.

<!-- pages:end -->
