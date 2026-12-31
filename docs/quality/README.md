# Quality gates and tests

The gates, the ratchet, the test levels and the coverage floors.

CI runs on every pull request. Two checks are required:

- `ci-ok` (`.github/workflows/ci.yml`, also on `main`): succeeds only when
  every other job did: `static` (evaluation, format), `quality`, `check` (the
  flake checks, the slow ones on a machine each), `flows` (the shell flows, in
  shards) and `storybook`.
- `policy` (`.github/workflows/policy.yml`): the PR title, and no gate
  loosened. It runs again when the title or a label changes. It runs the
  base branch's workflow and scripts and only reads the pull request through
  the API, so a change to the policy applies once it is merged.

Pull requests from forks run on GitHub's runners, never on the owner's machine.

Nix builds carry over between runs (`tools/ci/runner/nix-cache.sh`), through a
cache disk on the owner's runner and GitHub's cache on GitHub's, one per job.
It holds only what the public caches lack. Pull requests read what `main` built and cannot
write to it. A check whose inputs did not change is then taken from the cache,
not run again. On the owner's runner a single job writes the disk (the one
`vmx watch --cache-job` names), so the other jobs' builds are not kept there.

## Gates

- `nix run .#quality`: size (100 code lines a file, 30 a function,
  10 files directly in a folder, the root excepted),
  complexity, parameters, nesting, duplicates, names, headers, module pages and
  the linters (`.quality.toml`). `nix run .#quality-fast` skips qmllint and
  clippy and is the pre-commit hook.
- `nix fmt` leaves no diff.
- The C++ compiles without a warning: the flake check `native-warnings` turns
  every warning into an error, which a normal build of a package does not.
- PR title: `type(scope): description`, 50 characters, lowercase, no period.
- Without the `gate-change` label, which only people with write access can
  add (it is not tied to a revision: the ruleset dismisses approvals on every
  new push; with it, `policy` still lists each loosening it excuses), these
  fail: a lower or removed coverage floor, a new or raised
  baseline entry (a moved file counts as new), and any change to the rules:
  `.quality.toml`, `scripts/quality/`, `tools/coverage/floor.py`,
  `tools/coverage/unloaded.py`, `nix/coverage.nix`, `tools/ci/`,
  `.github/workflows/`, `.github/rulesets/`, `.github/CODEOWNERS`,
  `flake.nix`, `nix/apps.nix`, `nix/checks.nix`, `nix/native-checks.nix`,
  `nix/packages.nix`, `nix/ui-env.nix`, `nix/ui-fonts.nix`, `nix/ui-node.nix`, `nix/ui-path.nix`
  and any
  `clippy.toml` or `.clippy.toml`. Not `flake.lock`: input bumps are routine
  and reviewed. Adding a coverage component is a good reason for the
  label. Code owner review stays the real barrier; this check only makes
  loosening visible.
- What is judged is the pull request's own change, from its merge base: a floor
  raised on `main` since then survives the three-way merge or conflicts, so
  branches need not be up to date (CI is serial).

## The ratchet

`quality-baseline.json` lists the debt that existed when a rule arrived. A
new violation, or a listed one that grows, fails. Entries only shrink:
`nix run .#quality -- --update-baseline` drops what was fixed. It never adds
an entry to a rule the file already has. A language new to `languages` in
`.quality.toml` enters with `--adopt <language>`, which lists its debt once
and refuses a language the baseline already holds.

## Running each level

| level | command |
|---|---|
| one crate | `cargo test` in `packages/<crate>` |
| everything headless | `nix flake check -L` (needs unprivileged user namespaces) |
| coverage table | `nix build .#coverage-data -o coverage-data && python3 tools/coverage/floor.py --data coverage-data --floors tools/coverage/floors.json` |
| shell flows, as CI | `nix run .#ci-ui-check -- --flows` |
| Storybook, as CI | `nix run .#ci-storybook-check` |
| shell goldens, local only | `nix run .#ui-check` |

The shell's golden shots are taken with the maintainer's theme and GPU. With
CI's default look all 11 differ by 45 to 99% while the flows pass, so CI
runs the flows and the goldens stay local. A golden comparison inside a flow
(the language switch) is skipped there too (`ISLA_UI_GOLDENS=skip`).

CI's Storybook run pins its fonts and their rendering (`nix/ui-fonts.nix`),
so update the story goldens with `nix run .#ci-storybook-check -- --update`.
A failed UI check prints the end of the sandbox's logs and an error
annotation per failure.

## Coverage floors

`tools/coverage/floors.json` holds each component's line coverage. A drop
below it fails `checks.coverage`. After adding tests, raise the floors with
the table's command plus `--update`; it never lowers one. `isla-files` has
0.2 points of tolerance, since identical sources measure 56.3 or 56.4%.
Every source file of a component counts, also the ones no test loads.
QML, C++ and `tools/monitors` (its layout test evaluates the script as text)
are tested but not measured.
