pragma Singleton

// Pastes the clipboard into the window that was focused when the launcher opened: Hyprland's sendshortcut sends it Ctrl+V, or Ctrl+Shift+V to a terminal.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services.state

// Hyprland's `sendshortcut` hands the key to the window by address, so it
// needs no virtual keyboard (wtype would also swap the seat's keymap for
// its own). arm() takes the window IslaState recorded as the launcher
// opened; send() waits for the clipboard to hold the item, the island to
// let go of the keyboard (Qt's application state turns inactive when it
// leaves Isla's last surface) and Hyprland's active window to be the
// recorded one again, then fires. If `deadline` passes first the paste
// goes out only when that window is the active one (the keyboard stayed
// on another view of the island); focus anywhere else (a click on another
// window), no window, or one closed since, and the item is only copied.
Singleton {
    id: root

    property string address: ""
    property bool due: false
    // Typed var: qmllint reads Qt.application as QQmlApplication, without
    // the `state` QtQuick adds.
    readonly property var app: Qt.application

    // Window classes that paste with Ctrl+Shift+V (Ctrl+V is a control
    // character there), matched anywhere in the class, or in the window's
    // process name, and in any case: footclient, org.gnome.Terminal,
    // org.gnome.Console, Ptyxis, and a kitty or Ghostty started with its
    // own --class (its process is still kitty or ghostty).
    readonly property var terminals: /kitty|foot|alacritty|wezterm|ghostty|konsole|ptyxis|console|terminal|xterm|rio|st-256color/i

    // Hyprland's client list carries the window's pid; it is read again at
    // each pick, well before the island lets go of the keyboard.
    function arm() {
        address = IslaState.launcherWindow;
        due = false;
        deadline.stop();
        if (address !== "")
            Hyprland.refreshToplevels();
    }

    function send() {
        if (address === "")
            return;
        due = true;
        deadline.restart();
        attempt(false);
    }

    function bare(a) {
        return String(a).replace(/^0x/, "");
    }

    // `late`: the deadline passed, so the keyboard need not have left.
    function attempt(late) {
        if (!due)
            return;
        const wanted = bare(address);
        const active = Hyprland.activeToplevel;
        const focused = active !== null && bare(active.address) === wanted;
        if (!late && (!focused || app.state === Qt.ApplicationActive))
            return;
        deadline.stop();
        due = false;
        address = "";
        const top = Hyprland.toplevels.values.find(t => bare(t.address) === wanted);
        if (!focused || !top)
            return;
        const mods = terminal(top) ? "CTRL SHIFT" : "CTRL"; // i18n: not text
        Hyprland.dispatch('hl.dsp.send_shortcut({ mods = "' + mods + '", key = "V", window = "address:0x' + wanted + '" })'); // i18n: not text
    }

    function terminal(top) {
        const pid = Number(top.lastIpcObject?.pid ?? 0);
        comm.path = pid > 0 ? "/proc/" + pid + "/comm" : "";
        const name = comm.path !== "" ? comm.text() : "";
        return terminals.test(top.wayland?.appId || String(top.lastIpcObject?.class ?? "")) || terminals.test(name);
    }

    // The window's process name, read when the paste goes out.
    FileView {
        id: comm

        blockLoading: true
        printErrors: false
    }

    Connections {
        target: root.app

        function onStateChanged() {
            root.attempt(false);
        }
    }

    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            root.attempt(false);
        }
    }

    Timer {
        id: deadline

        interval: 1000
        onTriggered: root.attempt(true)
    }
}
