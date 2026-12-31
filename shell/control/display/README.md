# Display page

The Control center's Display page, and what the Settings app's Displays adds to it for each monitor.

`DisplayPage` is the page: brightness per monitor, night light and the links. Embedded in the Settings app it loads `scale/DisplayExtras` instead of the brightness group: the monitor picker, the picked monitor's brightness and contrast, and its Picture, Gaming and Screen tabs (`levels/`). A row exists only for a control the monitor answered (`services/display`, `DdcMonitor.controls`). Values that are not the user's own travel on the `value` spring, so keep the rows alive across monitors rather than rebuilding them.

<!-- pages:start -->

## Small folders

- `levels/`: The picked monitor's controls in Settings: brightness, contrast and the tabs.
- `monitor/`: A monitor's name row and lost EDID hint.
- `scale/`: The Settings app's monitor picker and its screen rows.
- `stage/`: The illustration that answers picture and gaming controls.

## Files

- `BrightnessGroup.qml`: The Display page's brightness group: per monitor its name and mode (and the safe mode hint when its EDID was lost), then its DDC/CI slider, disabled where the monitor does not answer.
- `DisplayLinks.qml`: The Display page's last group: Wallpaper and theme, Turn off monitors with its key, and More settings into the Settings app's Displays.
- `DisplayPage.qml`: The Control center's Display page: brightness per monitor over DDC/CI (with a hint for a monitor whose EDID was lost), night light with its warmth and schedule, then Wallpaper and theme and Turn off monitors; in the Settings app (Displays) the monitor picker and the picked monitor's settings instead of the sliders.
- `InfoRow.qml`: A Display page row that only informs: the glyph slot, a bold title over a dim line, and whatever control sits at its end; it never lights.
- `Keycap.qml`: A key combination shown as a keycap ("Super+Shift+O"): 11 px bold dim on the fill, radius 8.
- `NightGroup.qml`: The Display page's night light group: the switch with its state line, the warmth slider (warmer to the right), the schedule and its hint or times.
- `NightTile.qml`: The Night light tile: on or off over its schedule (NightLight), until when or when it next turns on; its chevron opens the Display page.
- `ScheduleDetail.qml`: What night light's schedule means, under its choice: Manual's note, the sunset and sunrise with the place, or Custom's From and To fields.
- `TimeField.qml`: A time of day field for night light's custom schedule: a dim label, then "21:00" in a small fill box that takes typing, the wheel, or the hub keys' Left and Right.

<!-- pages:end -->
