# Home widgets

The user's widgets on the Home panel: a 4 column grid, any number of them, placed freely.

A widget is a glance, plus `apps` and `notifications` (`defs/`), looked up in `Widgets`. A glance declares its content with `GlanceDef`'s `widget` and `sizes`; without them `grid/FallbackWidget` makes its S and Wide forms. `layout/HomeLayout` reads the saved `hubLayout`, keeps the widgets that cannot be drawn now (a plugin turned off, media not playing) and writes every change with its undo.

The rules of `layout/layout.js`: a widget stays where it is put, what collides moves down, only fully empty rows close, and two of the same size swap.

- Placement tests: [`tools/home`](../../../tools/README.md)
- For plugins: [`docs/plugins/README.md`](../../../docs/plugins/README.md#home-widgets)

<!-- pages:start -->

## Small folders

- `defs/`: The `GlanceDef`s of the two widgets that are not glances: apps and notifications.
- `grid/`: The grid and its cells at rest: placement on screen, scrolling and each widget's content.
- `layout/`: The pure placement rules, the saved layout and the object that changes it.
- `widgets/`: The content of the apps, notifications and media widgets at each size.

## Files

- `Widgets.qml`: Every widget Home can hold: each glance of the user's order, plus the apps and the notifications.

<!-- pages:end -->
