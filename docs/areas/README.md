# Areas

The repo holds three projects that ship on their own: the Isla shell, the
islaOS landing page and the Storybook. Each is an area: a set of paths,
and one flake package that builds it. All share one CI workflow. A new
project joins the same way (see Adding an area).

|Area|Paths|Builds with|Ships|
|---|---|---|---|
|core|everything not listed below: `shell/`, `packages/` (but the two below), `modules/`, `icons/`, `sandbox/`, `tools/`, `scripts/`, `docs/`|the shell's packages, `nix flake check`|the flake, consumed by the NixOS config|
|site|`site/`, `packages/isla-site/`|`nix build .#site`|islaos.org, deployed by hand (`site/README.md`)|
|storybook|`storybook/`, `packages/isla-storybook/`|`nix build .#storybook`|design.islaos.org, `wrangler deploy` from `storybook/` by hand (`storybook/README.md`)|

The core stays at the repo root on purpose: Home Manager, Quickshell and
every doc address the shell as `shell/`, so moving it would break
consumers for no gain. The web areas are self-contained folders beside it.

## What an area may read from another

Only the web areas read the core, and only through files their package's
`fileset` names:

- site reads `shell/services/guide/features.js` and
  `shell/services/state/Glyphs.qml` (the feature list in llms.txt).
- storybook reads `shell/services/theme/` and
  `shell/services/state/Theme.qml` (the theme tokens and fonts, through
  the Vite plugin in `storybook/.storybook/isla-shell.js`).

The core never reads a web area, and site and storybook never read each
other.

## Quality gates

`.github/workflows/ci.yml` runs the whole repo on every pull request, with
no path filters: see `docs/quality/README.md`. The baseline and the module pages are
shared, so every area keeps them current.

## Adding an area

1. A folder at the root with its own `README.md` (what it is, how to run,
   build and ship it).
2. A package in `packages/<name>/` whose `src` is a `lib.fileset` of that
   folder plus any core file it reads; exposed in `flake.nix` as a package
   and a check.
3. Nothing in CI: `nix flake check` picks the new check up.
4. A row in the table above, and in AGENTS.md's Layout.
