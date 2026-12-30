pragma ComponentBehavior: Bound

// Isla's lock screen, isla-lock: its own Quickshell process on this same config root (so `qs.*` resolves as in the island), the session lock over every screen and, with ISLA_DEV=1, its test hooks.
//
// Started as `qs -p <shell>/lock.qml` by its supervisor
// (modules/lock/isla-lock-session.sh) in isla-lock.service, a user unit of
// its own, never in the island's process or cgroup: a crash, restart or
// switch of the island (its web views included) or of isla-idle never
// touches the lock, and a crash of the lock leaves the compositor locked
// until the supervisor starts it again. No
// QtWebEngine here; the same render loop and animation driver as the
// island (shell.qml says why).
//@ pragma Env QSG_RENDER_LOOP = threaded
//@ pragma Env QSG_USE_SIMPLE_ANIMATION_DRIVER = 1
//@ pragma IconTheme Isla
// No primary output: IslaState (through Theme) would otherwise read
// Hyprland's monitors, which opens the compositor's event stream and
// wakes the lock on every window title a terminal changes behind it.
//@ pragma Env ISLA_PRIMARY_OUTPUT = -

import Quickshell
import qs.lock

ShellRoot {
    // The lock never hot reloads: a reload mid-lock would drop the PAM
    // conversation and replay the lock-in.
    settings.watchFiles: false

    LockSession {
        id: lockSession
    }

    LazyLoader {
        active: Quickshell.env("ISLA_DEV") === "1" // i18n: not text

        LockDev {
            session: lockSession
        }
    }
}
