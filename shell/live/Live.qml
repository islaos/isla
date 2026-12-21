pragma Singleton

// The live ISO session's facts: whether this is the live session, whether the welcome still waits for a choice, and the installer's start.
import QtQuick
import Quickshell
import Quickshell.Io

// ISLA_LIVE_INSTALLER (set only on the live ISO, by
// modules/islaos/calamares) is the command that starts the installer.
// Without it nothing of the live session shows, so an installed system
// never meets the welcome or the Install button.
Singleton {
    id: live

    readonly property string command: Quickshell.env("ISLA_LIVE_INSTALLER") || ""
    readonly property bool enabled: command !== ""
    // The welcome opens as the session starts and stays until Install or Try.
    property bool welcoming: enabled
    // The installer is open (the command has not exited).
    readonly property bool installing: run.running

    function install() {
        welcoming = false;
        if (enabled && !run.running)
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
