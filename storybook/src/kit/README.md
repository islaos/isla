# Kit

The kit is the set of base components every Isla screen in this Storybook is built from. Each one ports a QML part of the shell where one exists, and proposes one where the shell has none yet. Everything is React 19 with inline styles on the `--isla-*` tokens, fonts come from `useIslaTheme().fonts`, and every hover, press, fade and spring is replayed from story time (`useTrack`, `useTween`, `useSpring`), so a frozen `islaTime` always shows the same frame. Stories live under `Kit/<Component>`.

Import from the barrel:

```js
import { Button, CircleButton, Row, TextField, ContextMenu, Toast, glyphs } from '../kit';
```

or from a component's own file (`src/kit/buttons/Button.jsx`) when a story wants only one.

- [Design](DESIGN.md): the component index with each API, spec tables, changes from the shell.

<!-- pages:start -->

## Small folders

- `buttons/`: The capsule button and the round icon button.
- `controls/`: Segmented control, slider, tabs and toggle.
- `core/`: The press effect, story time tracks, focus layers and glyphs.
- `feedback/`: Toast, tooltip, empty state, spinner and loading rows.
- `fields/`: The text field and the search field.
- `identity/`: App icon, avatar and badge.
- `menu/`: The context menu, its geometry and its keyboard.
- `rows/`: The list row.
- `surface/`: The sheet, raised and overlay surfaces, and the scrim.

## Files

- `index.js`: The kit's barrel: every base component, hook and spec the Isla screens import, from one path (`../kit` or `src/kit`).

<!-- pages:end -->
