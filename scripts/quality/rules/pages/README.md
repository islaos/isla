# Module pages

The tree of pages an agent walks from `INDEX.md` down to the code: each page lists only its own children.

A folder with a `README.md` is a module. In a page, what sits between the lines `<!-- pages:start -->` and `<!-- pages:end -->` is generated from the first sentence of each child page and of each source file; everything else is written by hand. The `[pages]` table in `.quality.toml` turns this on:

- `min_files`: a folder this big should have a page; until it does, its parent lists it as "no page yet".
- `max_lines`: the longest a page may be.
- `containers`: folder names that only hold modules, such as `src`, and are shown through.
