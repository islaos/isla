pragma ComponentBehavior: Bound

// Isla's greeter, isla-greeter: the login screen greetd shows at boot, its own Quickshell process on this same config root (so `qs.*` resolves as in the island and the lock), one surface on every screen.
//
// Started as `qs -p <shell>/greeter.qml` by modules/greeter's session
// script inside the minimal Hyprland greetd starts for the `greeter` user
// (modules/greeter/hyprland.lua). It asks greetd for the user's password
// (qs.services.greeter) and launches the session. No QtWebEngine here; the
// same render loop and animation driver as the island and the lock.
//@ pragma Env QSG_RENDER_LOOP = threaded
//@ pragma Env QSG_USE_SIMPLE_ANIMATION_DRIVER = 1
//@ pragma IconTheme Isla
// No primary output: IslaState (through Theme) would otherwise read
// Hyprland's monitors.
//@ pragma Env ISLA_PRIMARY_OUTPUT = -

import Quickshell
import qs.greeter

ShellRoot {
    settings.watchFiles: false

    GreeterSession {}
}
