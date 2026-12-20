# Quality checker

The `nix run .#quality` gates: size, structure, naming, headers, folder READMEs, pattern rules and linters, ratcheted against a baseline.

The baseline path is the one `.quality.toml` names. The checker is shared byte for byte with the other repos that use it; only `.quality.toml` differs.

## Gates

- Size: `file-size` (120 code lines), `loose-files`, `function-size` (60 lines), `complexity` (15), `params` (6), `nesting` (6), across QML, Rust, JS, JSX, CSS, Nix, shell and Python.
- Content: `file-header`, `no-dash` (em and en dashes), `qml-hardcoded-color`, `story-hardcoded-color`, `duplicates` (12-line windows).
- Linters: qmllint and clippy (slow, CI only), rustfmt, statix, deadnix, shellcheck.
- `--fast` skips the slow linters (pre-commit). Update the ratchet with `--update-baseline`; never edit `quality-baseline.json` by hand.
- Tests: `python3 -m unittest discover -s tests -t .` here, or `nix build .#checks.x86_64-linux.quality-tests`.

The UI regression gates (storybook render check, shell goldens, flows) live in `tools/ui/`, see its README.
