# Settings

The Settings app: a sidebar of sections and the page of the chosen one, inside the island.

`SettingsAppView.qml` is the activity and builds `SettingsFrame.qml` only while the app is open. `sections.js` is the list of sections. A section with `control` shows the Control center's own page; the others are in `pages/`.

Do not write a second version of a Control center page. `host/PageHost.qml` answers the `view` contract that page expects, with `embedded` set.

- Running it: [`docs/sandbox.md`](../../../docs/sandbox.md#the-settings-app)

<!-- pages:start -->

## Modules

- [`pages/`](pages/README.md): The pages only the Settings app has, one folder per section.

## Small folders

- `host/`: What builds and hosts the pages: the page table, the `view` contract and the stage that keeps only the section on screen.
- `parts/`: The hint line and the text field shared by the pages.
- `side/`: The sidebar with its right-click menu, the reset of a section and the link to the Control center.

## Files

- `SectionHeading.qml`: The Settings app's section heading: the title (24 bold) over its one-line sub, revealed like Calendar's frame.
- `SectionScroll.qml`: The Settings app's scrolling page area: the section's page stage under a fade mask, with edge scrolling and follow-the-focus.
- `SettingsAppView.qml`: The Settings app: the island grown to 1000x660 with the sections' sidebar and the section's page under its heading, every page at most 640 wide.
- `SettingsFrame.qml`: The Settings app's frame: the sidebar, the section's heading, its page scrolling under it, the toast, and the keys that walk them.
- `SettingsIpc.qml`: The `isla-settings` IPC target: opens the Settings app at a section on the focused monitor, toggles it (Super+Shift+comma), closes it and reports it.
- `sections.js`: The Settings app's sidebar: its groups and sections in order, each with its title, glyph key and the Control center page it hosts, if any.
- `system-sections.js`: The sections of the Settings sidebar's System group, in order (sections.js reads them).

<!-- pages:end -->
