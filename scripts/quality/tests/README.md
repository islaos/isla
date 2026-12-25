# Checker tests

Unit tests for the ratchet and the rules, and an end to end run of the checker on a throwaway git repo; `nix flake check` runs them as `quality-tests`, or by hand `cd scripts/quality && python3 -m unittest discover -s tests -t .` with lizard and tokei on the PATH.

Add a case here with every change to a rule or to the ratchet.

<!-- pages:start -->

## Files

- `__init__.py`: Test package of the quality checker: discovered by unittest from scripts/quality.
- `test_adopt.py`: End to end: a language added to the config brings its debt into the baseline once.
- `test_blocks.py`: Tests of the function finders: QML blocks, shell functions and lizard's parameters and nesting.
- `test_end_to_end.py`: End to end: the checker on a throwaway git repo, proving the ratchet fails on growth and on new violations.
- `test_formatters.py`: Tests of the formatter adapters: what clang-format's report and qmlformat's copies turn into.
- `test_pages.py`: Tests of the module pages: what a page lists, and the failures the check reports.
- `test_ratchet.py`: Tests of the ratchet: what counts as worse, better, new or stray, and that shrinking never adds.
- `test_rules.py`: Tests of naming, the root's loose-file exemption, duplicate detection and the text check pattern rules rely on.

<!-- pages:end -->
