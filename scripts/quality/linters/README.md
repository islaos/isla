# Checker linters

Adapters that run external linters (statix, deadnix, shellcheck, qmllint, clippy, rustfmt, clang-format, ruff, shfmt, stylua, prettier, qmlformat) and count findings per file.

`.quality.toml` names the linters that run, and `--fast` skips the ones it lists as slow. An adapter only counts findings, so run the linter itself to read them.

<!-- pages:start -->

## Files

- `adapters.py`: Linter adapters: run each external linter and count its findings per file.
- `formatters.py`: Formatter adapters: count the files each formatter would change.
- `qml_imports.py`: qmllint's import environment: Nix-provided QML dirs plus generated module dirs.
- `qml_lint.py`: The qmllint adapter: lints the QML in one process per CPU and counts the findings per file.
- `tools.py`: Shared helpers of the linter adapters: running a tool, reading its JSON and mapping its paths.

<!-- pages:end -->
