# Isla

A Dynamic Island style shell for Hyprland, written in Quickshell QML: one pill
at the top center that is the bar, the app launcher, notifications, Spotify,
YouTube Music, WhatsApp, Slack, Discord, Telegram and a file manager (Isla
Files). An open source (MIT) flake: a Home Manager and NixOS module, and
islaOS, the installable image built on it.

Start at `INDEX.md` and follow its links down to the module you need: each
module's `README.md` explains it and lists only its own children. Do not read the
pages of modules your task does not touch.

## Where things are

[`INDEX.md`](INDEX.md) lists the areas, and each module's `README.md` its own
children. Every page also says how its module works and what to avoid there.

- Guides by subject: [`docs/README.md`](docs/README.md)
- How the pieces fit: [`docs/architecture.md`](docs/architecture.md)
- The words of the interface: [`docs/terms.md`](docs/terms.md)
- The flake's outputs: [`nix/README.md`](nix/README.md)
- The website and the component reference: [`site/README.md`](site/README.md),
  [`storybook/README.md`](storybook/README.md). When a component's look or
  motion is in question, its story is the target: tune it first, then make the
  QML match.

## Testing

Read `docs/sandbox.md` before testing any change. All testing happens in
`isla-sandbox`, never on the live session: do not stop the user's `quickshell`
service, move the real pointer, or `hyprctl reload` the user's Hyprland.

```bash
nix run .#isla-sandbox -- start ./shell
nix flake check --no-build
nice -n 19 nix build --max-jobs 2 --cores 4 .#isla-files .#isla-sandbox
```

`isla-sandbox` and `quickshell-webengine` need the patched QtWebEngine,
which comes from Isla's binary cache (`docs/qt.md`). If `nix build
--dry-run` lists `qtwebengine-*.drv` as to be built, the cache is missing
or the pin moved: that is a Chromium build, never start it by accident.

To try uncommitted changes in the real session, point the consuming
flake's `isla` input at the local checkout (`--override-input isla
path:<checkout>`) and rebuild.

Beyond the sandbox, two headless gates guard the UI against drifting from
the mock (details in `tools/ui/README.md`): `nix run .#storybook-check`
(every story renders, snapshots of key stories) and `nix run .#ui-check`
(shell states diffed against goldens, geometry from the `spec.json` files,
and micro-interaction flows such as Esc layers and Super shortcuts). Both are
slow, run on demand and in CI docs, not in pre-commit. After an intended visual
change, update the shell's goldens with `nix run .#ui-check -- --update` and
Storybook's with `nix run .#ci-storybook-check -- --update`.

## Areas and CI

The repo is three areas that build and ship apart: core (the shell and
everything at the root), site (`site/`) and storybook (`storybook/`).
One CI workflow, `ci.yml`, runs every gate and test on every pull request
and reports as `ci-ok`. A web area reads the core only through the files
its package's fileset names. `docs/areas/README.md` has the table, the
rules and how to add an area.

## Code quality

`nix run .#quality` runs every gate; CI (`.github/workflows/ci.yml`) runs
it, a `nix fmt` check, `nix flake check` (every test and the coverage
floors) and the UI flows; `docs/quality/README.md` has the levels and how to run
each. The pre-commit hook runs nixfmt and `quality --fast` (everything but
qmllint and clippy). The checker in `scripts/quality` is shared with other
repos; only `.quality.toml` differs.

- Files: at most 100 code lines (tokei) and 10 files directly in a folder
  (the repository root excepted); group more into subfolders named after what
  they hold.
- Functions: at most 30 code lines and complexity 15 (lizard for Rust, JS,
  JSX, Python; QML `function` bodies and `onFoo: { ... }` handlers, and
  shell functions too), at most 6 parameters and nesting depth 6.
- No hardcoded colours in QML or stories (use theme tokens), no duplicated
  12-line windows, no em or en dashes anywhere.
- Names: `PascalCase.qml`, `snake_case` for Rust and Python, `kebab-case`
  for everything else.
- Every source file starts with a one-line comment saying what it does
  (after any shebang or pragma). The module pages (`INDEX.md`, each
  module's `README.md`) list their files with these; run
  `nix run .#quality -- --write-index` after adding, moving or
  re-describing a file.
- Module pages: a folder of 20 files or more has a `README.md` (a title, one
  sentence, how it works, at most 100 lines); a smaller one has a sentence in
  its parent's page. When a change makes a page's text false, fix the page in
  the same pull request.
- Linters: qmllint, clippy, rustfmt, clang-format, ruff, shfmt, stylua,
  prettier, qmlformat, statix, deadnix, shellcheck (ratcheted per file),
  nixfmt (must be clean).

The ratchet: `quality-baseline.json` lists the violations that predate the
gates. The check fails on any new violation, on a listed one getting worse,
and on a listed one that improved while the baseline still has the old value:
run `nix run .#quality -- --update-baseline`, which only lowers or drops
entries. Never add to the baseline by hand; fix the code instead.

Review guideline (not lintable, checked by a reviewer before merge):

- One responsibility per file and component; no god components.
- Small interfaces: few properties and functions exposed, the rest private.
- Views depend on services (`shell/services`, the app singletons), never on
  other concrete views' internals.
- Split a growing file by responsibility, not by line count.
- An animated colour (`Behavior on color`, `ColorAnimation`) never fades
  between ends that differ in both alpha and RGB: Qt fades a colour's
  channels apart, so an opaque surface to a fill token, or anything to
  `"transparent"` (black), flashes darker or lighter than both ends.
  Same-RGB ends (a fill token and `Qt.alpha(token, 0)`) and two opaque
  ends (`Theme.over(fill, ground)`) may keep a colour animation; a fill
  whose RGB differs from the surface under it is a `HoverFill`
  (`shell/ui/motion/`, an opacity fade).

## Rules

- English for all code, comments, docs and commits. No em or en dashes.
- User-facing text is English too, in the terms of `docs/terms.md`; dates
  and times use Qt's formatting, never hand-written names.
- No employer names, no personal data.
- Commit titles are `type(scope): lowercase imperative`, at most 50
  characters, with a `- ` bullet body and the last line exactly
  `Co-Authored-By: Claude <noreply@anthropic.com>`.
- `nix fmt` before committing.
