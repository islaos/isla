# Contributing to Isla

Thank you for your interest in contributing to Isla!

## How to contribute

1. **Open an issue first.** Before writing code, open an
   [issue](https://github.com/islaos/isla/issues/new/choose) describing the
   bug, feature or improvement, so we can agree on the approach.
2. **Pull requests are open to everyone.** Every pull request needs the
   maintainer's approval before it is merged.
3. **Review cadence.** Isla is maintained by one person; PRs are reviewed on a
   best-effort basis. Thank you for your patience!

Please follow the [code of conduct](CODE_OF_CONDUCT.md). For questions, see
[SUPPORT](SUPPORT.md).

## Workflow (PR to main)

- **No direct commits to `main`:** every change lands through a pull request.
- **Branch naming:** branch from `main` with a prefix: `feat/<name>`,
  `fix/<name>`, `refactor/<name>`, `perf/<name>`, `docs/<name>`, `ci/<name>`
  or `chore/<name>`.
- **Squash merge only:** PRs are squashed into `main` and their branches are
  deleted.
- **Conventional PR title:** it becomes the squash commit title:
  `type(scope): description`, lowercase, imperative, at most 50 characters, no
  period.

## Where to start

- Read [`AGENTS.md`](../AGENTS.md) (the rules) and [`INDEX.md`](../INDEX.md), the top of the module pages:
  follow its links to the module you need.
- [`docs/`](../docs/README.md) indexes the guides, among them
  [development](../docs/development.md) and
  [architecture](../docs/architecture.md).
- Every directory under `shell/` is a QML module (`import qs.<path>`).
- Storybook (`storybook/`) is the design reference for components: tune the
  story first, then make the QML match it.

## Testing

All testing happens in `isla-sandbox`, a headless Hyprland harness, never on
your live session. [`docs/sandbox.md`](../docs/sandbox.md) explains how to drive
it, fake system services and compare against the mocks.

```bash
nix run .#isla-sandbox -- start ./shell
```

The Qt stack is patched (QtWebEngine and Qt Quick, see [`docs/qt.md`](../docs/qt.md)).
It comes built from `https://cache.islaos.org`; without that substituter and its
key, Nix compiles Chromium, which takes hours: check `nix build --dry-run` before building anything that
lists `qtwebengine`.

## Quality gates

`nix run .#quality` runs every gate; the pre-commit hook (`nix develop`
installs it) runs `nix fmt` and `quality --fast`. New code meets the size
limits below; older files over them are listed in `quality-baseline.json`.

- Files: at most 100 code lines, and 10 files directly in a folder (the repository
  root excepted).
- Functions: at most 30 code lines and complexity 15.
- Names: `PascalCase.qml`, `snake_case` for Rust and Python, `kebab-case`
  for everything else.
- Every source file starts with a one-line comment saying what it does; run
  `nix run .#quality -- --write-index` after adding, moving or re-describing a
  file.
- Linters: qmllint, clippy, rustfmt, clang-format, ruff, shfmt, stylua, prettier, qmlformat, statix, deadnix, shellcheck, nixfmt.
- `quality-baseline.json` may only shrink: fix the code, never add to it.

## Language

Code, comments, tests, commit messages, PR descriptions and documentation are
written in English. User-facing text follows the glossary in
[`docs/terms.md`](../docs/terms.md). No em dashes or en dashes.

## License

By contributing, you agree that your contributions are licensed under the
[MIT License](../LICENSE). Patches to third-party code under `packages/`
(Quickshell, QtWebEngine, Qt Quick) are licensed under those projects' own
license, LGPL-3.0.
