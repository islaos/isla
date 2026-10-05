pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

// The island is the session's only on-screen display. It reacts to state,
// not to keys: whatever moved the default sink (media keys through
// Noctalia, a scroll on the island, pavucontrol) or changed the track, the
// focused monitor's island briefly shows it, and every new change restarts
// the clock.
Singleton {
    id: root

    // "volume", "track", or "" when nothing is on display.
    property string kind: ""
    // Output the display is on.
    property string screen: ""

    // State settling at startup (the sink appearing, a player's first
    // metadata) is not a change worth announcing.
    property bool armed: false

    function show(what) {
        if (!armed)
            return;
        const focused = Hyprland.focusedMonitor;
        screen = focused ? focused.name : IslaState.primaryScreen;
        kind = what;
        hide.interval = what === "volume" ? 1500 : 2600;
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

    Connections {
        target: Media

        function onTitleChanged() {
            if (Media.playing && Media.title !== "")
                root.show("track");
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
