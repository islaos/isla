pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Shell-wide state and actions: where the launcher is open, launching apps,
// and opening Noctalia panels. Windows only read from here.
Singleton {
    id: root

    property bool launcherOpen: false
    // Output name (e.g. "DP-2") the launcher is shown on.
    property string launcherScreen: ""

    // The output that gets the workspace strip: ISLAND_PRIMARY_OUTPUT, or
    // Hyprland's first monitor.
    readonly property string primaryScreen: {
        const configured = Quickshell.env("ISLAND_PRIMARY_OUTPUT");
        if (configured)
            return configured;
        let first = null;
        for (const m of Hyprland.monitors.values)
            if (first === null || m.id < first.id)
                first = m;
        return first ? first.name : "";
    }

    function openLauncher() {
        const focused = Hyprland.focusedMonitor;
        launcherScreen = focused ? focused.name : primaryScreen;
        launcherOpen = true;
    }

    function closeLauncher() {
        launcherOpen = false;
    }

    function toggleLauncher() {
        if (launcherOpen)
            closeLauncher();
        else
            openLauncher();
    }

    // Focuses the app's existing window, or starts it, through the session
    // helper so the launcher and the keybinds share one behavior. The
    // entry's command is its Exec split into words, field codes removed.
    function launch(entry) {
        launcher.command = ["hypr-focus-or-launch", ...entry.command];
        launcher.startDetached();
        closeLauncher();
    }

    // Opens a Noctalia panel, e.g. ["panel-toggle", "control-center", "audio"].
    function noctalia(args) {
        Quickshell.execDetached(["noctalia", "msg"].concat(args));
    }

    Process {
        id: launcher
    }
}
