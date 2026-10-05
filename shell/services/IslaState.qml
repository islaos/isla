pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Shell-wide state and actions: where the launcher is open, launching apps,
// opening Noctalia panels, and the settings that survive restarts. Windows
// only read from here.
Singleton {
    id: root

    property bool launcherOpen: false
    // Output name (e.g. "DP-2") the launcher is shown on.
    property string launcherScreen: ""
    // Output whose island was opened from the keyboard (togglePeek), as if
    // hovered; empty when none.
    property string peekScreen: ""
    // Output the Spotify app view is open on; empty when closed.
    property string spotifyScreen: ""
    // Output the WhatsApp view is open on; empty when closed.
    property string whatsappScreen: ""

    // Persisted in $XDG_STATE_HOME/isla/state.json.
    // Off: the island floats over windows like Apple's. On: Hyprland keeps
    // a strip the height of the resting pill free of windows.
    readonly property bool reserve: saved.reserve
    readonly property bool dnd: saved.dnd
    // Minimal pill on every monitor: the clock (and media while playing)
    // only, without the workspace strip and status glyphs.
    readonly property bool minimal: saved.minimal
    // WhatsApp's chat list folded away (Ctrl+B in the page).
    readonly property bool whatsappFolded: saved.whatsappFolded

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/isla"

    // The output that gets the workspace strip: ISLA_PRIMARY_OUTPUT, or
    // Hyprland's first monitor.
    readonly property string primaryScreen: {
        const configured = Quickshell.env("ISLA_PRIMARY_OUTPUT");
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
        spotifyScreen = "";
        whatsappScreen = "";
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

    function togglePeek() {
        const focused = Hyprland.focusedMonitor;
        const name = focused ? focused.name : primaryScreen;
        peekScreen = peekScreen === name ? "" : name;
    }

    function openSpotify() {
        const focused = Hyprland.focusedMonitor;
        launcherOpen = false;
        whatsappScreen = "";
        spotifyScreen = focused ? focused.name : primaryScreen;
    }

    function closeSpotify() {
        spotifyScreen = "";
    }

    function toggleSpotify() {
        if (spotifyScreen !== "")
            closeSpotify();
        else
            openSpotify();
    }

    // WhatsApp keeps running in the background from its first open on, so
    // its notifications arrive, and starts with the island again after a
    // restart; quitWhatsApp (its menu's Quit item) stops it until the next
    // open.
    readonly property bool whatsappRunning: saved.whatsappRunning

    function openWhatsApp() {
        const focused = Hyprland.focusedMonitor;
        launcherOpen = false;
        spotifyScreen = "";
        saved.whatsappRunning = true;
        whatsappScreen = focused ? focused.name : primaryScreen;
    }

    function closeWhatsApp() {
        whatsappScreen = "";
    }

    function toggleWhatsApp() {
        if (whatsappScreen !== "")
            closeWhatsApp();
        else
            openWhatsApp();
    }

    function quitWhatsApp() {
        whatsappScreen = "";
        saved.whatsappRunning = false;
    }

    function toggleReserve() {
        saved.reserve = !saved.reserve;
    }

    function toggleDnd() {
        saved.dnd = !saved.dnd;
    }

    function toggleMinimal() {
        saved.minimal = !saved.minimal;
    }

    function setWhatsappFolded(folded) {
        if (saved.whatsappFolded !== folded)
            saved.whatsappFolded = folded;
    }

    // Focuses the app's existing window, or starts it, through the session
    // helper so the launcher and the keybinds share one behavior. The
    // entry's command is its Exec split into words, field codes removed.
    function launch(entry) {
        focusOrLaunch(entry);
        closeLauncher();
    }

    function focusOrLaunch(entry) {
        Quickshell.execDetached(["hypr-focus-or-launch", ...entry.command]);
    }

    // Opens a Noctalia panel, e.g. ["panel-toggle", "control-center", "audio"].
    function noctalia(args) {
        Quickshell.execDetached(["noctalia", "msg"].concat(args));
    }

    FileView {
        id: stateFile

        path: root.stateDir + "/state.json"
        printErrors: false
        // A first run has no file yet: write the defaults so the next
        // toggle has something to update.
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                mkdir.running = true;
        }
        onAdapterUpdated: writeAdapter()

        adapter: JsonAdapter {
            id: saved

            property bool reserve: false
            property bool dnd: false
            property bool minimal: false
            property bool whatsappFolded: false
            property bool whatsappRunning: false
        }
    }

    Process {
        id: mkdir

        command: ["mkdir", "-p", root.stateDir]
        onExited: stateFile.writeAdapter()
    }
}
