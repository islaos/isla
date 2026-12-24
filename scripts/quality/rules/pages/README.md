# Module pages

The tree of pages an agent walks from `INDEX.md` down to the code: each page lists only its own children.

A folder with a `README.md` is a module. In a page, what sits between the lines `<!-- pages:start -->` and `<!-- pages:end -->` is generated from the first sentence of each child page and of each source file; everything else is written by hand. The `[pages]` table in `.quality.toml` turns this on:

- `min_files`: a folder this big needs a page. A smaller one is a line in its parent's page: the sentence of its `mod.rs` or `default.nix`, or one written by hand in that line, which the generator keeps.
- `max_lines`: the longest a page may be.
- `containers`: folder names that only hold modules, such as `src`, and are shown through.
