pragma Singleton

// The Settings app's state: the monitor it is open on and its section, opened from the launcher, Super+Shift+comma, `isla-settings` and every More settings row.
import QtQuick
import Quickshell

// One app view at a time, like the calendar: opening closes the launcher
// and every other app (IslaState.closeApps), and any of those opening
// closes this one (IslaState.appsClosing). `page` is a section id of
// apps/settings/sections.js; one it does not know keeps the last section.
Singleton {
    id: root

    // Output the app is open on; empty when closed.
    property string screen: ""
    property string page: "network"
    // What the host has for the sections that need it (sections.js
    // `needs`): "lock" while Isla's lock screen runs (ISLA_LOCKER).
    readonly property var has: Quickshell.env("ISLA_LOCKER") ? ["lock"] : []

    function open(where, section) {
        IslaState.closeApps("settings");
        if (section)
            page = section;
        screen = IslaState.targetScreen(where);
    }

    function close() {
        screen = "";
    }

    function toggle(where) {
        if (screen !== "")
            close();
        else
            open(where, "");
    }

    Connections {
        target: IslaState

        function onAppsClosing(keep) {
            if (keep !== "settings")
                root.close();
        }
    }
}
