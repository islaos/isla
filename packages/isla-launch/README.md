# isla-launch

The command that launches apps from the island.

It focuses the app's open window when there is one and starts the app otherwise. The island matches windows to apps the same way in [`shell/services/system/windows/WindowMatch.qml`](../../shell/services/system/windows/WindowMatch.qml), so change both together.

<!-- pages:start -->

## Small folders

- `tests/`: Runs the command against a fake `hyprctl` and `systemd-run`.

## Files

- `default.nix`: isla-launch: how the island opens an app, focusing its window when it has one. hyprctl and systemd-run are the session's.
- `launch.sh`: isla-launch COMMAND [ARG...]: focuses the open window of the app a command starts, or starts it.

<!-- pages:end -->
