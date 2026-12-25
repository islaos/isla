# Quality checker

The `nix run .#quality` gates: size, structure, naming, headers, folder READMEs, pattern rules and linters, ratcheted against a baseline.

The baseline path is the one `.quality.toml` names. The checker is shared byte for byte with the other repos that use it; only `.quality.toml` differs.

## Gates

- Size: `file-size`, `loose-files`, `function-size`, `complexity`, `params` and `nesting`, across the `languages` of `.quality.toml`, with its `[limits]`.
- Content: `file-header`, `no-dash` (em and en dashes), `qml-hardcoded-color`, `story-hardcoded-color`, `duplicates` (12-line windows).
- Linters: qmllint and clippy (slow, CI only), rustfmt, clang-format (C++ and shaders), ruff (lint and format), shfmt, stylua, prettier (JS, JSX and CSS), qmlformat, statix, deadnix, shellcheck.
- `--fast` skips the slow linters (pre-commit). Update the ratchet with `--update-baseline`; never edit `quality-baseline.json` by hand.
- A language newly added to `languages` brings its debt in once with `--adopt <language>`; the checker refuses a second time.
- Tests: `python3 -m unittest discover -s tests -t .` here, or `nix build .#checks.x86_64-linux.quality-tests`.

The UI regression gates (storybook render check, shell goldens, flows) live in `tools/ui/`, see its README.

<!-- pages:start -->

## Modules

- [`core/`](core/README.md): The repository model the rules read (config, file list, languages, exemptions) and the ratchet that compares results with the baseline.
- [`linters/`](linters/README.md): Adapters that run external linters (statix, deadnix, shellcheck, qmllint, clippy, rustfmt, clang-format, ruff, shfmt, stylua, prettier, qmlformat) and count findings per file.
- [`rules/`](rules/README.md): One module per family of rules: layout, naming and headers, size metrics, pattern rules, and the INDEX.md renderer.
- [`tests/`](tests/README.md): Unit tests for the ratchet and the rules, and an end to end run of the checker on a throwaway git repo; `nix flake check` runs them as `quality-tests`, or by hand `cd scripts/quality && python3 -m unittest discover -s tests -t .` with lizard and tokei on the PATH.

## Files

- `clippy.nix`: Clippy over a buildRustPackage crate, offline on its vendored deps, emitting cargo's JSON messages.
- `default.nix`: Packages the quality checker with the linters the repo's .quality.toml names.
- `main.py`: Quality gate entrypoint: runs every rule and linter, then applies the baseline ratchet.

<!-- pages:end -->
