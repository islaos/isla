# Scripts

The quality checker that gates every change.

It reads `.quality.toml` and fails when a count grows past `quality-baseline.json`. The pre-commit hook runs it with `--fast`.

- What the gates are and how CI runs them: [`docs/quality`](../docs/quality/README.md)

<!-- pages:start -->

## Modules

- [`quality/`](quality/README.md): The `nix run .#quality` gates: size, structure, naming, headers, folder READMEs, pattern rules and linters, ratcheted against a baseline.

<!-- pages:end -->
