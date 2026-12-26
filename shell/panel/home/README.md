# Home widgets

The user's widgets on the Home panel: a 4 column grid, any number of them, placed freely.

A widget is a glance, plus `apps` and `notifications` (`defs/`), looked up in `Widgets`. A glance declares its content with `GlanceDef`'s `widget` and `sizes`; without them `cell/FallbackWidget` makes its S and Wide forms. `layout/HomeLayout` reads the saved `hubLayout`, keeps the widgets that cannot be drawn now (a plugin turned off, media not playing) and writes every change with its undo.

The rules of `layout/layout.js`: a widget stays where it is put, what collides moves down, only fully empty rows close, and two of the same size swap.

- Placement tests: [`tools/home`](../../../tools/README.md)
- For plugins: [`docs/plugins/README.md`](../../../docs/plugins/README.md#home-widgets)

<!-- pages:start -->

## Small folders

- `cell/`: One widget on the grid: its face, the press and hold, and the content at each size.
- `defs/`: The `GlanceDef`s of the two widgets that are not glances: apps and notifications.
- `edit/`: Edit mode: its state, drag, keys, footer bar, badges and the right-click menu.
- `gallery/`: The gallery that adds widgets.
- `grid/`: The grid: placement on screen, scrolling, the drop slot and where widgets lead.
- `layout/`: The pure placement rules, the saved layout and the object that changes it.
- `widgets/`: The content of the apps, notifications and media widgets at each size.

## Files

- `Widgets.qml`: Every widget Home can hold: each glance of the user's order, plus the apps and the notifications.

<!-- pages:end -->
