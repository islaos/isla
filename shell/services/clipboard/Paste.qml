pragma Singleton

// Pastes the clipboard into the window that was focused under the launcher: Hyprland's sendshortcut sends it Ctrl+V, or Ctrl+Shift+V to a terminal.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Hyprland's `sendshortcut` hands the key to the window by address, so it
// needs no virtual keyboard (wtype would also swap the seat's keymap for
// its own) and no keyboard focus. arm() remembers the window while the
// launcher still covers it; send() fires once the clipboard holds the
// item, a moment after the launcher let go of the keyboard so the window
// is focused again when the paste lands.
Singleton {
    id: root

    property string address: ""
    property bool terminal: false

    // Terminals paste with Ctrl+Shift+V (Ctrl+V is a control character there).
    readonly property var terminals: /kitty|foot|alacritty|wezterm|ghostty|konsole|ptyxis|console|terminal|xterm|rio|st-256color/i

    function arm() {
        const top = Hyprland.activeToplevel;
        address = top ? String(top.address) : "";
        const app = ToplevelManager.activeToplevel;
        terminal = terminals.test(app ? app.appId : "");
    }

    function send() {
        if (address !== "")
            timer.restart();
    }

    Timer {
        id: timer

        interval: 150
        onTriggered: {
            const target = root.address.startsWith("0x") ? root.address : "0x" + root.address;
            Hyprland.dispatch("sendshortcut " + (root.terminal ? "CTRL SHIFT" : "CTRL") + ", V, address:" + target);
            root.address = "";
        }
    }
}
