# Mouse page

The Settings app's Mouse page. A group exists only for what the mouse answers.

`MousePage` is the page. `sensitivity/` holds DPI and report rate, dimmed while the mouse's own profile is in charge; `clicks/` holds actuation, rapid trigger and haptics, one setting for both buttons or one each; `art/` holds the drawings that answer them, whose loops pause through `MotionGate`.

<!-- pages:start -->

## Small folders

- `art/`: The click depth drawing and the report rate strip.
- `clicks/`: The Clicks group: the button picker and its three sliders.
- `sensitivity/`: The Sensitivity group: DPI and report rate.

## Files

- `MousePage.qml`: The Settings app's Mouse: the Logitech mouse found, its state and battery, its sensitivity and its clicks.
- `OwnProfileGroup.qml`: The warning while the mouse's own profile holds DPI and report rate, with the way to take them over.
- `UseOwnGroup.qml`: The way back to the profile in the mouse's memory, once Isla sets DPI and report rate.

<!-- pages:end -->
