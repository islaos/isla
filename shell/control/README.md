# Control center

The Control center: quick toggles and the pages for sound, network, Bluetooth, display and power.

`ControlView` is the activity. It walks a stack of pages, and only the page on screen exists. `FrontPage` is the first one. `services/island/ControlCenter.qml` opens the screen at a page. The Settings app shows the same pages with `embedded` set, so a page must work in both places.

To add a quick toggle, write its file in `tiles/` and list it in `ControlTiles.qml`. State and system calls belong in `services/`.

<!-- pages:start -->

## Modules

- [`display/`](display/README.md): The Control center's Display page, and what the Settings app's Displays adds to it for each monitor.

## Small folders

- `bluetooth/`: The Bluetooth page: the adapter, paired devices and the scan for others.
- `forms/`: The API key form that web services share.
- `host/`: Which pages exist by name, and loading the one on screen.
- `inuse/`: The front page's rows for apps using the microphone, a camera or the screen.
- `network/`: The Network page: wired, Wi-Fi with its password form, and details.
- `parts/`: The rows, groups, sliders and buttons the pages are built from.
- `power/`: The Power page: power mode, Keep awake and the session actions.
- `sound/`: The Sound page: devices, app volumes and the input level.
- `states/`: The loading, empty and error states of a page.
- `tiles/`: The quick toggle tiles, one file each, and the tile that draws them.

## Files

- `ControlExits.qml`: The Control center's exits: to the Settings app and to the VPN card, each closing or handing the screen over and coming back after.
- `ControlHead.qml`: A Control center page's head: the back button (or the head icon), the title over a dim line, and the page's trailing control.
- `ControlPage.qml`: One Control center page's frame: its head, then its groups in a column that scrolls inside the card when it outgrows it; in the Settings app, the groups alone.
- `ControlTiles.qml`: The Control center's tiles in the concept's order; the grid shows the available ones.
- `ControlView.qml`: The Control center activity (Super+C): a card grown from the island with the quick toggles and the system pages, one page at a time.
- `FrontPage.qml`: The Control center's front: the head with the layout chip, the apps using the microphone, a camera or the screen, the quick toggle tiles, and the quick volume slider into the Sound page.
- `LayoutChip.qml`: The Control center's keyboard layout chip: the layout's code on a fill pill; a click switches to the next layout and its OSD shows.
- `MoreRow.qml`: A Control center page's "More settings" row: the app cog, what the Settings app adds, and a click that opens the app at that section; absent inside the app.
- `TileGrid.qml`: The Control center's tile grid: 3 columns, 8 apart, a row of 88 px tiles per three, whatever ControlTiles lists.

<!-- pages:end -->
