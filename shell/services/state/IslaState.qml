pragma Singleton

// Shell-wide state and actions: open views, app launching, Noctalia panels, saved settings.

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
    // Output the Files view is open on; empty when closed.
    property string filesScreen: ""
    // Output the Slack view is open on; empty when closed.
    property string slackScreen: ""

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
    // Slack's sidebar folded away (Ctrl+B in the page), the mention count
    // in the resting pill, and banners for channel messages (off: they go
    // to the history only). The last two are toggles in Slack's status
    // menu.
    readonly property bool slackFolded: saved.slackFolded
    readonly property bool slackPillCount: saved.slackPillCount
    readonly property bool slackChannelBanners: saved.slackChannelBanners
    // Text size in the Slack view on top of the monitor scale, changed with
    // Ctrl+= / Ctrl+- / Ctrl+0 there. The view grows with it (SlackView).
    readonly property real slackZoom: saved.slackZoom

    function zoomSlack(step) {
        const steps = [0.9, 1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.75, 2];
        let i = steps.findIndex(s => s >= saved.slackZoom - 0.001);
        if (i < 0)
            i = steps.length - 1;
        if (step === "reset")
            saved.slackZoom = 1.4;
        else if (step === "in")
            saved.slackZoom = steps[Math.min(steps.length - 1, i + 1)];
        else
            saved.slackZoom = steps[Math.max(0, i - 1)];
    }
    // Files: "list" or "grid", the sort key ("name", "modified", "size",
    // "kind"), its direction, and whether hidden files show.
    readonly property string filesView: saved.filesView
    readonly property string filesSort: saved.filesSort
    readonly property bool filesSortDesc: saved.filesSortDesc
    readonly property bool filesHidden: saved.filesHidden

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

    // On `screen` (an output name) when the caller knows it, as the hover
    // panel does, else on the focused monitor.
    function openLauncher(screen) {
        launcherScreen = targetScreen(screen);
        spotifyScreen = "";
        whatsappScreen = "";
        filesScreen = "";
        slackScreen = "";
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

    // The output an app view opens on: `screen` (an output name) when the
    // caller knows it, as the hover panel and the launcher do, else the
    // focused monitor.
    function targetScreen(screen) {
        if (screen)
            return screen;
        const focused = Hyprland.focusedMonitor;
        return focused ? focused.name : primaryScreen;
    }

    function openSpotify(screen) {
        launcherOpen = false;
        whatsappScreen = "";
        filesScreen = "";
        slackScreen = "";
        spotifyScreen = targetScreen(screen);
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
    // Unread chats, from the page title; 0 while WhatsApp is not running.
    property int whatsappUnread: 0

    function openWhatsApp(screen) {
        launcherOpen = false;
        spotifyScreen = "";
        filesScreen = "";
        slackScreen = "";
        saved.whatsappRunning = true;
        whatsappScreen = targetScreen(screen);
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

    // Files on `screen` (an output name), or on the focused monitor.
    function openFiles(screen) {
        launcherOpen = false;
        spotifyScreen = "";
        whatsappScreen = "";
        slackScreen = "";
        filesScreen = targetScreen(screen);
    }

    function closeFiles() {
        filesScreen = "";
    }

    function toggleFiles() {
        if (filesScreen !== "")
            closeFiles();
        else
            openFiles();
    }

    function setFilesPref(key, value) {
        if (saved[key] !== value)
            saved[key] = value;
    }

    // Slack runs in the background like WhatsApp: from its first open on,
    // until quitSlack (its status menu's Quit item).
    readonly property bool slackRunning: saved.slackRunning
    // Mentions and direct messages waiting, read off the page; 0 while
    // Slack is not running.
    property int slackUnread: 0

    function openSlack(screen) {
        launcherOpen = false;
        spotifyScreen = "";
        whatsappScreen = "";
        filesScreen = "";
        saved.slackRunning = true;
        slackScreen = targetScreen(screen);
    }

    function closeSlack() {
        slackScreen = "";
    }

    function toggleSlack() {
        if (slackScreen !== "")
            closeSlack();
        else
            openSlack();
    }

    function quitSlack() {
        slackScreen = "";
        saved.slackRunning = false;
    }

    // slackFolded, slackPillCount or slackChannelBanners.
    function setSlackPref(key, value) {
        if (saved[key] !== value)
            saved[key] = value;
    }

    // The island's own apps: buttons in the hover panel and launcher
    // results. Adding one is adding an entry here.
    component App: QtObject {
        required property string name
        // Nerd Font glyph, drawn when the icon theme has no `icon`.
        required property string glyph
        // Icon theme name; drawn instead of the glyph when the theme has it.
        // The hover panel's dock draws its white "isla-mono-<icon>" twin.
        property string icon
        readonly property string iconSource: icon !== "" ? Quickshell.iconPath(icon, true) : ""
        // Keybind hint shown on hover, e.g. "Super+W".
        property string shortcut
        property string description
        // Extra launcher search terms.
        property var keywords: []
        // Count badge on the dock button when above 0.
        property int unread: 0

        // Emitted to open the app's view on `screen` (an output name).
        signal openRequested(string screen)
    }

    readonly property list<App> apps: [
        App {
            name: "WhatsApp"
            glyph: Theme.glyph.whatsapp
            icon: "whatsapp"
            shortcut: "Super+W"
            description: "Chats in the island"
            keywords: ["chat", "messages"]
            unread: root.whatsappUnread
            onOpenRequested: screen => root.openWhatsApp(screen)
        },
        App {
            name: "Slack"
            glyph: Theme.glyph.slack
            icon: "slack"
            shortcut: "Super+A"
            description: "Workspaces in the island"
            keywords: ["chat", "messages", "work"]
            unread: root.slackUnread
            onOpenRequested: screen => root.openSlack(screen)
        },
        App {
            name: "Spotify"
            glyph: Theme.glyph.spotify
            icon: "spotify"
            shortcut: "Super+S"
            description: "Music in the island"
            keywords: ["music", "player"]
            onOpenRequested: screen => root.openSpotify(screen)
        },
        App {
            name: "Files"
            glyph: String.fromCodePoint(0xF024B)
            icon: "org.gnome.Nautilus"
            shortcut: "Super+E"
            description: "Browse, search and print files"
            keywords: ["files", "folders", "documents"]
            onOpenRequested: screen => root.openFiles(screen)
        }
    ]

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
            property bool slackRunning: false
            property bool slackFolded: false
            property bool slackPillCount: true
            property bool slackChannelBanners: true
            property real slackZoom: 1.4
            property string filesView: "list"
            property string filesSort: "name"
            property bool filesSortDesc: false
            property bool filesHidden: false
        }
    }

    Process {
        id: mkdir

        command: ["mkdir", "-p", root.stateDir]
        onExited: stateFile.writeAdapter()
    }
}
