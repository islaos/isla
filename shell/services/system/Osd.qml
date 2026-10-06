pragma Singleton

// Decides when the OSDs show: volume and track changes, on the focused monitor.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.state

// The island is the session's only on-screen display. It reacts to state,
// not to keys: whatever moved the default sink (media keys through
// Noctalia, a scroll on the island, pavucontrol) or changed the track, the
// focused monitor's island briefly shows it, and every new change restarts
// the clock.
Singleton {
    id: root

    // "volume", "track", "layout", or "" when nothing is on display.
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
        if (!armed)
            return;
        const focused = Hyprland.focusedMonitor;
        screen = focused ? focused.name : IslaState.primaryScreen;
        kind = what;
        hide.interval = what === "volume" ? 1500 : what === "layout" ? 1100 : 3000;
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
    }

    // Track changes are announced by Media (music players and Spotify,
    // including a Spotify Connect change on another device, and media keys):
    // a browser tab starting a video is not news.
    Connections {
        target: Media

        function onAnnounce() {
            root.show("track");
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

    Timer {
        id: hide

        onTriggered: root.kind = ""
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }
}
