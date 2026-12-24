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
`--states`, `--flows`, `--config DIR`; `storybook-check` also takes `--dist`,
`--jobs` (default 2), `--smoke` and `--shots`. Set `ISLA_SANDBOX` to attach to a
running sandbox instead of booting one (not with `--update`: it has its own HOME).

Flows covered: Esc closes one layer at a time; Super tap opens the launcher;
Super+I, Super+C and Super+V open the hub, control center and clipboard;
Super+grave opens the overview; right click on the pill opens the glance menu;
the floating camera opens in its corner, keeps it across shapes and comes back there;
the language changes live on the open Control center and
back (`i18n.mjs`, which also holds the pt-BR states; `i18n-settings.mjs` holds
the pt-BR Settings pages);
hover does not expand the pill by default (with a positive control for
`hover=expand`); a notification arrives, Clear all empties the history and Undo brings it back.

Not covered: the Alt+Tab switcher (the sandbox has no windows), the web apps
(they need logins) and mail and system (no story to compare with).

## Goldens

After a change that moves the UI on purpose, regenerate the goldens with
`nix run .#ui-check -- --update` and `nix run .#ci-storybook-check -- --update`,
then review the PNG diff in git.

Goldens never show host data: the sandbox gets invented folders, disk and sample
numbers (`lib/fixture-home.mjs`, the `isladev*` fakes), so no shot depends on the machine.

The mock distance in `goldens/shell/mock.json` is the pixel difference between
a shell shot and the story of the same size. Backgrounds and sample data
dominate it, so it is a trend ratchet: it fails only when a state grows more
than 2 points above the recorded value.
