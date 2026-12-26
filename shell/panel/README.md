# Home panel

The panel that a click on Home or Super+I opens: status, media, glances, apps, tray and notifications.

`ExpandedView` is the activity and lays the sections out from top to bottom: the header and what is live stay put, the user's widgets scroll below, the tray and tools are the footer. It owns no data: the glances come from `shell/glances/`, the rest from services and the notification history. A glance opened from here closes back to the panel.

The panel's menus are drawn inside the island, not as native popups.

- Reference: [`storybook/src/shell`](../../storybook/src/shell/README.md)

<!-- pages:start -->

## Modules

- [`home/`](home/README.md): The user's widgets on the Home panel: a 4 column grid, any number of them, placed freely.

## Small folders

- `hub/`: The hub's parts: live strip, app button, tools, menus and keyboard.
- `media/`: The media card's titles, like button, transport and time labels.
- `sections/`: The panel split into header, upper and lower sections.
- `tray/`: The tray row's buttons and menu rows.

## Files

- `CoverGlow.qml`: A soft elliptical glow of the cover's color, behind the media card's art.
- `ExpandedView.qml`: The Home panel activity, Isla's hub: clock, weather, status, the live strip, the widget grid, tray and tools.
- `MediaCard.qml`: Now playing card in the panel: art with the cover's glow, titles and like, transport and a seekable bar.
- `MediaSeekBar.qml`: The media card's progress bar: 4 px at rest, 6 px with a 12 px knob on hover, seeks on release.
- `PanelHeader.qml`: The hover panel's clock and weather, over a caption line (date or the hovered status).
- `StatusButtons.qml`: The panel's network, volume and Bluetooth buttons into the Control center, each at its page.
- `TrayMenu.qml`: A tray app's menu drawn by the island, with drill-in submenus.
- `TrayRow.qml`: The panel's tray row: one icon button per tray app, opening its window or menu.

<!-- pages:end -->
