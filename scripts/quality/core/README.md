# Checker core

The repository model the rules read (config, file list, languages, exemptions) and the ratchet that compares results with the baseline.

`main.py` loads one `Repo` and hands it to every rule and linter, which return a count per file. The ratchet fails on a count that grew, and also on one that shrank until the baseline is updated.

<!-- pages:start -->

## Files

- `baseline.py`: The commands that write the baseline: create it, shrink it, or adopt a newly listed language.
- `languages.py`: Languages by file extension or shebang: which files the checker treats as which source language.
- `ratchet.py`: Ratchet: compare current violations with quality-baseline.json, which may only shrink.
- `repo.py`: Repository model for the quality checker: config, file list, languages, exemptions.

<!-- pages:end -->
