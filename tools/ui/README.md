# UI checks

Headless regression checks that keep the shell and the apps matching the mock
(the Storybook in `storybook/`, the main design reference).

| Command | What it does | Cost |
|---|---|---|
| `nix run .#storybook-check` | Renders all stories in agent-browser (fails on an empty root, an error display or a page error) and diffs the `snapshots.mjs` stories against `goldens/storybook/` | about 2 min |
| `nix run .#ui-check` | Boots `isla-sandbox`, puts the shell in each state of `states.mjs`, diffs against `goldens/shell/`, asserts geometry from the `spec.json` files and ratchets the distance to the mock | about 2 min |
| `nix run .#ui-check -- --flows` | Only the micro-interaction flows of `flows.mjs` | about 1 min |
| `nix flake check` (`ui-tools`) | Unit tests of the PNG and diff helpers | seconds |

Flags: `--update` rewrites goldens (and the mock distances), `--only NAME`,
`--states`, `--flows`, `--shard I/N`, `--config DIR`; `storybook-check` also
takes `--dist`, `--jobs` (default: one per CPU, at most 4), `--smoke` and
`--shots`. Set `ISLA_SANDBOX` to attach to a
running sandbox instead of booting one (not with `--update`: it has its own HOME).

Flows covered: Esc closes one layer at a time; Super tap opens the launcher;
Super+I, Super+C and Super+V open the hub, control center and clipboard;
Super+grave opens the overview; right click on the pill opens the glance menu;
the floating camera opens in its corner, keeps it across shapes and comes back there;
the Settings scroll bars show only on their own strip or during a drag;
the language changes live on the open Control center and
back (`i18n.mjs`, which also holds the pt-BR states; `i18n-settings.mjs` holds
the pt-BR Settings pages);
hover does not expand the pill by default (with a positive control for
`hover=expand`); a notification arrives, Clear all empties the history and Undo brings it back.

Not covered: the Alt+Tab switcher (the sandbox has no windows), the web apps
(they need logins) and mail and system (no story to compare with).

## Goldens

A story's golden is in `goldens/storybook/<first word of its title>/`; a shell state's is in
`goldens/shell/apps/` or `goldens/shell/island/`, a pt-BR one in `goldens/shell/pt-br/<group>/`.
`goldenFile` in `lib/golden.mjs` holds the rule.

After a change that moves the UI on purpose, regenerate the goldens with
`nix run .#ui-check -- --update` and `nix run .#ci-storybook-check -- --update`,
then review the PNG diff in git.

Goldens never show host data: the sandbox gets invented folders, disk and sample
numbers (`lib/fixture-home.mjs`, the `isladev*` fakes), so no shot depends on the machine.

The mock distance in `goldens/shell/mock.json` is the pixel difference between
a shell shot and the story of the same size. Backgrounds and sample data
dominate it, so it is a trend ratchet: it fails only when a state grows more
than 2 points above the recorded value.

<!-- pages:start -->

## Small folders

- `flows/`: Flows with their own setup: the Super binds, the floating camera, notifications, plugins and scroll bars.
- `goldens/`: The stored shots of the shell states and of the stories.
- `lib/`: Shared helpers: the sandbox and browser sessions, the PNG diff, goldens and the invented HOME.
- `tests/`: Unit tests of those helpers.

## Files

- `flows.mjs`: Functional micro-interaction flows: real keys and pointer through the sandbox, state read back through the dev IPC.
- `i18n-glances.mjs`: The pt-BR goldens of the glance cards whose content holds still (the weather and System cards on invented numbers, a paused timer), and a language change with a card open.
- `i18n-look.mjs`: What the language checks share: choosing a language and waiting for the screen to read a certain way.
- `i18n-settings.mjs`: The Settings app's pt-BR goldens, one a page; the Plugins one with the example plugin installed.
- `i18n.mjs`: The translation layer's UI checks (docs/i18n/README.md): the Control center pages in pt-BR, and a live language change and back.
- `snapshots.mjs`: The stories with golden shots: the ones the shell states line up with, plus the Kit and key app views.
- `states.mjs`: The shell states the UI checks drive: how to reach each one, where to shoot it, which mock story shows it, which spec numbers it must match.
- `storybook-check.mjs`: Renders every story of the built Storybook with agent-browser, fails on page errors or an empty root, and diffs key stories with golden shots.
- `ui-check.mjs`: The shell's UI regression check: drives an isla-sandbox through the named states and flows, compares shots with goldens and the mock.

<!-- pages:end -->
