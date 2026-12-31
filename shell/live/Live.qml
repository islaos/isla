pragma Singleton

// The live ISO session's facts: whether this is the live session, whether the welcome still waits for a choice, and the installer's start.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// ISLA_LIVE_INSTALLER (set only on the live ISO, by
// modules/islaos/calamares) is the command that starts the installer.
// Without it nothing of the live session shows, so an installed system
// never meets the welcome or the Install button.
Singleton {
    id: live

    readonly property string command: Quickshell.env("ISLA_LIVE_INSTALLER") || "" // i18n: not text
    readonly property bool enabled: command !== ""
    // The welcome opens as the session starts and stays until Install or Try.
    property bool welcoming: enabled
    // The installer is open: started here, or its window came from the launcher or a terminal.
    readonly property bool installing: run.running || (enabled && ToplevelManager.toplevels.values.some(t => t.appId === "io.calamares.calamares"))

    function install() {
        welcoming = false;
        if (enabled && !installing)
            run.running = true;
    }

    // Try islaOS: the welcome goes, the Install button stays.
    function tryIt() {
        welcoming = false;
    }

    Process {
        id: run

        command: [live.command]
    }
}
