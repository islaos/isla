# Launcher

The app launcher, with calculator, emoji and clipboard modes.

`LauncherView` is the activity: it owns the field and routes the keys. The first character typed picks a mode (`modes.js`), and `parts/ModeBody.qml` shows that mode's body, a `LauncherBody` in its own folder. The data comes from services: apps from `services/desktop/`, system results from `services/guide/`, sums and emoji from `services/launcher/`, the history from `services/clipboard/`.

- Reference: [`storybook/src/shell`](../../storybook/src/shell/README.md)
- Testing the modes: [`docs/sandbox.md`](../../docs/sandbox.md#launcher-modes)

<!-- pages:start -->

## Small folders

- `apps/`: The plain search: app and system results in one list, and what running one does.
- `calc/`: The calculator mode and its result block.
- `clipboard/`: The clipboard mode: pinned items and history.
- `emoji/`: The emoji mode's grid.
- `parts/`: What the modes share: the body type, key routing, hints and empty states.
- `system/`: System results in the search, the screen recorder's included.

## Files

- `LauncherField.qml`: The launcher's field: the mode's glyph, the text, the placeholder naming the prefixes, and the mode chips on the right.
- `LauncherView.qml`: The launcher activity: the field, and below it the mode its first character picks (apps and system results, calculator, emoji, clipboard).
- `ModeChip.qml`: One of the launcher field's mode chips (=, :, >): a 32 px circle on the fill, toggled (accent glyph and dot) while its mode is on.
- `modes.js`: The launcher's modes: the first character typed picks one (= calculator, : emoji, > clipboard), the rest is its query.

<!-- pages:end -->
