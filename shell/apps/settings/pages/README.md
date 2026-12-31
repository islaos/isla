# Settings pages

The pages only the Settings app has, one folder per section.

Each page gets the app's `PageHost` as `view` and is told when it is `shown`. To add one: a folder here, its section in [`sections.js`](../sections.js) and its component and `map` entry in [`host/AppPages.qml`](../host/AppPages.qml).

<!-- pages:start -->

## Modules

- [`mouse/`](mouse/README.md): The Settings app's Mouse page.

## Small folders

- `about/`: The versions of what is underneath, read each time it opens.
- `apps/`: One switch per app the island can run.
- `camera/`: The floating camera: source, frame and picture.
- `devices/`: What the Mouse and Headset pages share: the device's name, state and battery.
- `features/`: Every Isla feature with its keys, a search and what is new.
- `focus/`: The Focus block: its sites, apps, schedule and time off.
- `games/`: Frame rate limits for Steam games and the MangoHud overlay.
- `headset/`: The Logitech headset: microphone, equalizer and power.
- `island/`: The island's own settings.
- `keyboard/`: The keyboard layouts and their order.
- `location/`: The place used by the weather and night light, automatic or by city.
- `lockidle/`: When the screen locks and the monitors turn off.
- `mail/`: Mail's accounts, banner mode and notification rules.
- `plugins/`: The installed plugins, their switches, permissions and settings.
- `privacy/`: Clipboard history and the in-use dots.
- `profiles/`: The saved device profiles: apply, save and delete.

<!-- pages:end -->
