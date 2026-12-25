# Checker rules

One module per family of rules: layout, naming and headers, size metrics, pattern rules, and the INDEX.md renderer.

`main.py` calls each rule, and `catalog.py` says what each one measures. A new regex rule needs no code: add a `[[pattern]]` to `.quality.toml`.

<!-- pages:start -->

## Modules

- [`pages/`](pages/README.md): The tree of pages an agent walks from `INDEX.md` down to the code: each page lists only its own children.

## Files

- `catalog.py`: The structural rules the checker runs and what each one measures.
- `comments.py`: Splits source text into code and comments, for the rules that read only one of them.
- `duplicates.py`: Duplicate code: runs of `duplicate_window` (off when unset) identical significant lines in two places, counted per file.
- `index.py`: INDEX.md, the agent map: every directory's purpose and, unless the config turns it off, every source file's header.
- `layout.py`: Layout rules: loose files and subdirectories per directory, and the README every directory opens with.
- `metrics.py`: Size metrics: code lines per file (tokei); per function lines, complexity, parameters and nesting (lizard).
- `naming.py`: Naming and header rules: each language's file name convention, and the one-line header every source opens with.
- `patterns.py`: Pattern rules: each `[[pattern]]` in the config is a regex counted per file and ratcheted under its own name.
- `qml_blocks.py`: The JavaScript inside QML: `function` bodies and signal handler blocks, cut out of the source text.
- `shell_blocks.py`: Shell functions: lizard has no shell parser, so `name() {` ...

<!-- pages:end -->
