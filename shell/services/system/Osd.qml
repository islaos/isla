pragma Singleton

// Decides when the OSDs show: volume, microphone, layout and brightness changes, on the focused monitor or the one that changed.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services.demo
import qs.services.state

// The island is the session's only on-screen display. It reacts to state,
// not to keys: whatever moved the default sink or source (the volume and
// mic keys through Isla's IPC, a scroll on the island, pavucontrol), the
// keyboard layout or demo mode, the focused monitor's island briefly shows
// it, and every new change restarts the clock. Track changes are the
// deck's track peek (pill/deck/TempState), which waits for `armed` too.
Singleton {
    id: root

    // "volume", "mic", "layout", "demo", "brightness", or "" when nothing
    // is on display.
    property string kind: ""
    // Output the display is on.
    property string screen: ""
    // Active keyboard layout name (Hyprland's keymap name, e.g.
    // "English (US)", "Portuguese (Brazil)") and its short code.
    property string layoutName: ""
    readonly property string layoutCode: {
        const n = layoutName.toLowerCase();
        if (n.indexOf("brazil") >= 0)
            return "BR";
        if (n.indexOf("english (us)") >= 0 || n === "english")
            return "US";
        const m = layoutName.match(/\(([^)]+)\)/);
        return (m ? m[1] : layoutName).slice(0, 3).toUpperCase();
    }

    // State settling at startup (the sink appearing, a player's first
    // metadata) is not a change worth announcing.
    property bool armed: false

    function show(what) {
        const focused = Hyprland.focusedMonitor;
        showOn(what, focused ? focused.name : IslaState.primaryScreen);
    }

    // On a given output: the brightness OSD shows on the monitor it changed.
    function showOn(what, output) {
        if (!armed)
            return;
        screen = output;
        kind = what;
        hide.restart();
    }

    Connections {
        target: SystemStatus

        function onVolumeChanged() {
            root.show("volume");
        }
        function onMutedChanged() {
            root.show("volume");
        }
        // Not the source's volume: WebRTC auto gain (Meet, Slack, Chrome)
        // rewrites it all through a call. The mic keys show it themselves.
        function onMicMutedChanged() {
            root.show("mic");
        }
    }

    // The layout at startup, before any switch reports one: the main
    // keyboard's keymap (the Control center's layout chip shows its code).
    Process {
        running: true
        command: ["hyprctl", "-j", "devices"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? [];
                    const main = keyboards.find(k => k.main) ?? keyboards[0];
                    if (main && root.layoutName === "")
                        root.layoutName = main.active_keymap;
                } catch (e) {
                    console.warn("isla: no keyboard layout from hyprctl", e);
                }
            }
        }
    }

    // Hyprland reports layout switches as `activelayout>>keyboard,layout`.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "activelayout")
                return;
            const data = event.data;
            const name = data.slice(data.lastIndexOf(",") + 1);
            if (name === "" || name === root.layoutName)
                return;
            root.layoutName = name;
            root.show("layout");
        }
    }

    Connections {
        target: Demo

        function onActiveChanged() {
            root.show("demo");
        }
    }

    // Every OSD holds 1.8 s from its last change (HANDOFF "OSDs").
    Timer {
        id: hide

        interval: 1800
        onTriggered: root.kind = ""
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }
}
