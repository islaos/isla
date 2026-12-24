# Settings

The Settings app (sidebar and every page) and the Control center (front
page, its tiles and sliders, and every page behind them), with the Bluetooth
pairing card, right click menus, keyboard focus, and the loading, error and
empty states of each place that waits on a service.

`flows/SettingsShell.jsx` draws each surface in one island over one history, and
`data/settings-act.js` patches it. `settings.spec.json` holds the numbers to compare
with the shell.

- [Design](DESIGN.md): stories and keys, spec tables, changes from the shell.

<!-- pages:start -->

## Small folders

- `app/`: The Settings app: sidebar, page registry and pages.
- `control/`: The Control center card, its front page and pages.
- `data/`: Fictional fixtures, the stories' state and every action.
- `flows/`: The stage, the story wrapper and the right click menus.
- `pairing/`: The Bluetooth pairing card and its words.
- `parts/`: Pieces shared by the settings screens: tiles, groups, rows and state lines.

## Files

- `App.stories.jsx`: Settings/App stories: the Settings app on every page of its sidebar, the right click menu on a sidebar tab, and keyboard focus.
- `ControlCenter.stories.jsx`: Settings/Control center stories: the front page, In use, each page, the Wi-Fi password form and its error, network details, a tile's right click menu and Wi-Fi off.
- `Flows.stories.jsx`: Settings/Flows stories: open Settings and move through its pages, toggle from the Control center, join a Wi-Fi with a password (one wrong try first), and pair a Bluetooth device.
- `Interactive.stories.jsx`: Settings/Interactive stories: the settings screens live, from rest, from the Control center, and from inside the app.
- `Pairing.stories.jsx`: Settings/Pairing stories: the Bluetooth pairing request in each of its kinds, armed after 600 ms, with its countdown.
- `States.stories.jsx`: Settings/States stories: the loading, error and empty states of the pages that wait on something (the Wi-Fi scan, ddcutil, nixos-version, the layouts, the city).

<!-- pages:end -->
