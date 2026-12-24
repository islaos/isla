# isla-idle

The Rust daemon that locks the session and turns the monitors off when idle.

It reads `idle.json` once at start. A systemd path unit restarts it when the file changes. logind, the compositor and the inhibitors send events into one channel. The state machine in `src/machine/` turns each into actions, and `src/main.rs` runs them. The locker is the program named by `ISLA_LOCKER`, started apart so a slow lock never blocks the events.

- Its unit and the settings path unit: [`modules/lock/units.nix`](../../modules/lock/units.nix)

<!-- pages:start -->

## Small folders

- `src/login/`: logind on the system bus: the session's Lock signal and LockedHint, PrepareForSleep, the "idle" in BlockInhibited (systemd's inhibitors), and the calls the machine asks for: lock the session, hold or release the sleep delay inhibitor.
- `src/machine/`: The idle state machine, with no I/O: events in (logind, the compositor, the inhibitors), actions out.
- `src/wayland/`: The compositor side: ext-idle-notify-v1 for Lock after and Turn off monitors after, and wlr-output-power-management for turning monitors off and on (no hyprctl).

## Files

- `default.nix`: isla-idle: Isla's idle daemon (isla-idle.service).
- `src/config.rs`: The settings, `$XDG_STATE_HOME/isla/idle.json` (the Settings app writes it, shell/services/power/IdleSettings.qml reads it the same way): `{"lockAfter": 600, "monitorsOffAfter": 300, "lockBeforeSleep": true, "appsKeepAwake": true}`.
- `src/main.rs`: isla-idle: Isla's idle daemon, what hypridle did for Isla.
- `src/screensaver.rs`: `org.freedesktop.ScreenSaver` on the session bus, the inhibit API browsers, players and games call: `Inhibit` hands out a cookie, `UnInhibit` returns it, and an app that leaves the bus loses its cookies.

<!-- pages:end -->
