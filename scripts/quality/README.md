# Quality checker

The `nix run .#quality` gates: size, structure, naming, headers, folder READMEs, pattern rules and linters, ratcheted against a baseline.

The baseline path is the one `.quality.toml` names. The checker is shared byte for byte with the other repos that use it; only `.quality.toml` differs.
