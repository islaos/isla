# Areas

The repo holds three projects that ship on their own: the Isla shell, the
islaOS landing page and the Storybook. Each is an area: a set of paths,
one flake package that builds it, and one CI workflow that runs only when
those paths change. A new project joins the same way (see Adding an area).

|Area|Paths|Builds with|CI|Ships|
|---|---|---|---|---|
|core|everything not listed below: `shell/`, `packages/` (but the two below), `modules/`, `icons/`, `sandbox/`, `tools/`, `scripts/`, `docs/`|the shell's packages, `nix flake check`|`.github/workflows/core.yml`: full quality gates, native tests, fuzz pass, sandbox tests|the flake, consumed by the NixOS config|
|site|`site/`, `packages/isla-site/`|`nix build .#site`|`.github/workflows/site.yml`: the page's build and the fast gates|islaos.org, deployed by hand (`site/README.md`)|
|storybook|`storybook/`, `packages/isla-storybook/`|`nix build .#storybook`|`.github/workflows/storybook.yml`: the Storybook's build and the fast gates|design.islaos.org, `wrangler deploy` from `storybook/` by hand (`storybook/README.md`)|

The core stays at the repo root on purpose: Home Manager, Quickshell and
every doc address the shell as `shell/`, so moving it would break
consumers for no gain. The web areas are self-contained folders beside it.

## What an area may read from another

Only the web areas read the core, and only through files their package's
`fileset` names, which their workflow's `paths` repeat:

- site reads `shell/services/guide/features.js` and
  `shell/services/state/Glyphs.qml` (the feature list in llms.txt).
- storybook reads `shell/services/theme/` and
  `shell/services/state/Theme.qml` (the theme tokens and fonts, through
  the Vite plugin in `storybook/.storybook/isla-shell.js`).

So a change to those shell files runs core and the area that reads them;
any other shell change runs core alone. The core never reads a web area,
and site and storybook never read each other. `flake.nix`, `flake.lock`
and `.quality.toml` run every area.

## Quality gates

`nix run .#quality` is the whole checker (qmllint and clippy included,
which need the shell's Qt and the Rust crates built). Web areas run
`nix run .#quality-fast`: the same rules over the whole repo without those
two linters, the pre-commit hook's set. The baseline and INDEX.md are
shared, so every area keeps them current.

## Adding an area

1. A folder at the root with its own `README.md` (what it is, how to run,
   build and ship it).
2. A package in `packages/<name>/` whose `src` is a `lib.fileset` of that
   folder plus any core file it reads; exposed in `flake.nix` as a package
   and a check.
3. A workflow `.github/workflows/<area>.yml` with `paths` set to the same
   files plus `flake.nix`, `flake.lock`, `.quality.toml` and itself, and
   the area's paths added to `core.yml`'s `paths-ignore`.
4. A row in the table above, and in AGENTS.md's Layout.
