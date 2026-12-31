# Tools

Test drivers, stand-ins for real services and measuring scripts, one folder per subject.

Nothing here ships with Isla. A `fake-*` script replaces a real command or service through an environment variable or `PATH`, so a sandbox test never touches the machine's own; [`docs/sandbox.md`](../docs/sandbox.md) says how to use each. The node tests run in the flake's checks ([`nix/`](../nix/README.md)).

<!-- pages:start -->

## Modules

- [`calendar/`](calendar/README.md): The scene driver that compares the calendar in the sandbox with the calendar mock.
- [`gestures/`](gestures/README.md): The scene driver that compares the island's gestures in the sandbox with the gestures mock.
- [`ui/`](ui/README.md): Headless regression checks that keep the shell and the apps matching the mock (the Storybook in `storybook/`, the main design reference).

## Small folders

- `audio/`: A fake `pw-dump` and `pw-cli` with two sound cards.
- `binds/`: Checks that the default Hyprland binds match the recorded ones.
- `ci/`: The pull request `policy` check, and the Nix cache and VM setup of CI runners.
- `coverage/`: The line coverage floor of each component.
- `display/`: A fake `ddcutil` for monitor brightness.
- `drive/`: A fake `rclone` with two Google accounts.
- `format/`: The Prettier plugin that reads the `.pragma` and `.import` lines of QML's JavaScript.
- `greeter/`: Runs the login screen in the sandbox.
- `guide/`: Fails when the Features guide drifts from the binds and IPC functions, and opens every Features row.
- `home/`: Node tests of the Home grid's placement and saved layout.
- `i18n/`: The translation checks and the catalog refresh.
- `lock/`: Runs the lock screen in the sandbox and measures it.
- `media/`: Tests of the shell's list of what plays, from fake players and tabs.
- `monitors/`: Node tests of the monitor layout rules.
- `open/`: A fake `xdg-open` that only logs the link.
- `perf/`: Scripts that measure frame rate, GUI thread load, stalls and latency in the sandbox.
- `plugins/`: Node tests of the plugin host's rules.
- `polkit/`: Checks Isla's polkit agent against the real `polkitd` on a throwaway bus.
- `profiles/`: The tests of a device profile's writes and of which one a game gets.
- `recorder/`: A fake `gpu-screen-recorder`.
- `themes/`: A contrast report of Isla's themes.
- `tray/`: Fake tray apps on the sandbox bus.
- `unicode/`: The generator of the Unicode ranges in `shell/services/text/name-table.js`.
- `vpn/`: Fake `nordvpn` and `pritunl-client` commands.
- `wallhaven/`: A fake `secret-tool`, so tests never touch the real keyring.
- `wallpaper/`: Measures the power and CPU cost of decoding a video wallpaper.

<!-- pages:end -->
