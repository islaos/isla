# Checker tests

Unit tests for the ratchet and the rules, and an end to end run of the checker on a throwaway git repo; `nix flake check` runs them as `quality-tests`, or by hand `cd scripts/quality && python3 -m unittest discover -s tests -t .` with lizard and tokei on the PATH.
