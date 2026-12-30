pragma Singleton

// The lock screen's keyboard facts: the active layout's code (US, BR) and whether Caps Lock is on, from hyprctl at start and again as keys are typed.
import QtQuick
import Quickshell
import Quickshell.Io
import "../system/layout.js" as Layout

// Nothing polls, and nothing of the compositor's event stream reaches the
// lock (Quickshell.Hyprland would wake it for every window title a
// terminal changes behind it). `hyprctl -j devices` gives the main
// keyboard's keymap and Caps Lock once at start; the form reports its keys
// (noteKey): a typed letter tells Caps Lock as it comes (upper case
// without Shift, or lower case with it, means it is on), and a key asks
// hyprctl again, at most once every 2 s and at once for Caps Lock, so a
// layout switched from another keyboard shows when typing starts.
Singleton {
    id: root

    property string layoutName: ""
    readonly property string layoutCode: Layout.code(layoutName)
    property bool capsLock: false

    function refresh() {
        if (!devices.running)
            devices.running = true;
        settle.restart();
    }

    // The next layout on every keyboard (the greeter's chip); the lock has
    // no button for it.
    function next() {
        if (!switching.running)
            switching.running = true;
    }

    function noteKey(event, released) {
        if (event.key === Qt.Key_CapsLock) {
            if (released)
                refresh();
            return;
        }
        if (!released && !settle.running)
            refresh();
        const t = event.text;
        if (released || t.length !== 1 || t.toLowerCase() === t.toUpperCase())
            return;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        capsLock = (t === t.toUpperCase()) !== shift;
    }

    Component.onCompleted: refresh()

    Timer {
        id: settle

        interval: 2000
    }

    Process {
        id: switching

        command: ["hyprctl", "switchxkblayout", "all", "next"]
        onExited: root.refresh()
    }

    Process {
        id: devices

        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? [];
                    const main = keyboards.find(k => k.main) ?? keyboards[0];
                    if (!main)
                        return;
                    root.layoutName = main.active_keymap;
                    root.capsLock = main.capsLock === true;
                } catch (e) {
                    console.warn("isla-lock: no keyboard from hyprctl", e); // i18n: not text
                }
            }
        }
    }
}
