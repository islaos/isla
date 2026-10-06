pragma Singleton

// Shell-wide state and actions: open views, app launching, Noctalia panels, saved settings.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import "steps.js" as Steps

// Shell-wide state and actions: where the launcher is open, launching apps,
// opening Noctalia panels, and the settings that survive restarts. Windows
// only read from here.
Singleton {
    id: root

    property bool launcherOpen: false
    // Output name (e.g. "DP-2") the launcher is shown on.
    property string launcherScreen: ""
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
    // The island's settings (gestures SPEC section 8, IslaSettings);
    // change them through setIslandPref and togglePinned.
    readonly property int idleDelay: saved.idleDelay
    readonly property string hover: saved.hover
    readonly property var expandWith: saved.expandWith
    readonly property bool pinned: saved.pinned
    readonly property bool workspaces: saved.workspaces
    readonly property bool wsNumber: saved.wsNumber
    readonly property bool trackPeek: saved.trackPeek
    readonly property string sync: saved.sync
    readonly property var glanceOrder: saved.glanceOrder
    readonly property var glanceHidden: saved.glanceHidden
    readonly property bool reducedMotion: saved.reducedMotion
    // Appearance: "auto", "light" or "dark", and the theme of each mode
    // (Theme resolves them; set through setIslandPref).
    readonly property string appearance: saved.appearance
    readonly property string lightTheme: saved.lightTheme
    readonly property string darkTheme: saved.darkTheme
    // The island's interface size, its text size on top, and the
    // notifications' (IslaSettings); Theme turns them into its factors.
    readonly property real uiScale: saved.uiScale
    readonly property real textScale: saved.textScale
    readonly property real noticeScale: saved.noticeScale
    // The interface sizes the settings offer and Super+Alt+= / - step
    // through.
    readonly property var uiScales: [0.9, 1, 1.1, 1.25, 1.5]

    // `step` is "in", "out" or "reset" (100%).
    function stepUiScale(step) {
        saved.uiScale = Steps.stepped(uiScales, saved.uiScale, step, 1);
    }
    // WhatsApp's chat list folded away (Ctrl+B in the page).
    readonly property bool whatsappFolded: saved.whatsappFolded
    // Slack's sidebar folded away (Ctrl+B in the page), the mention count
    // in the resting pill, and banners for channel messages (off: they go
    // to the history only). The last two are toggles in Slack's status
    // menu.
    readonly property bool slackFolded: saved.slackFolded
    readonly property bool slackPillCount: saved.slackPillCount
    readonly property bool slackChannelBanners: saved.slackChannelBanners
    // Text size in a web app's view (Slack, WhatsApp) on top of the monitor
    // scale, changed with Ctrl+= / Ctrl+- / Ctrl+0 there. The view grows
    // with it (WebAppView). Saved as "<appId>Zoom".
    readonly property real slackZoom: saved.slackZoom
    readonly property real whatsappZoom: saved.whatsappZoom

    // `step` is "in", "out" or "reset" (back to the app's default).
    function zoomApp(appId, step) {
        const key = appId + "Zoom";
        saved[key] = Steps.stepped([0.9, 1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.75, 2], saved[key], step, appId === "slack" ? 1.4 : 1);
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

    // The output an app view opens on: `screen` (an output name) when the
    // caller knows it, as the hover panel and the launcher do, else the
    // focused monitor.
    function targetScreen(screen) {
        if (screen)
            return screen;
        const focused = Hyprland.focusedMonitor;
        return focused ? focused.name : primaryScreen;
    }

    // A Spotify player is up (spotifyd, the desktop client): the island's
    // Spotify plays through it.
    readonly property bool spotifyRunning: Mpris.players.values.some(p => /spotif/i.test([p.identity, p.desktopEntry, p.dbusName].join(" ")))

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

    // The island's own apps (IslaApp): buttons in the hover panel and
    // launcher results. Adding one is adding an entry here. Typed QtObject
    // because the linter loses `list<IslaApp>` when it also lints IslaApp.qml.
    readonly property list<QtObject> apps: [
        IslaApp {
            name: "WhatsApp"
            glyph: Theme.glyph.whatsapp
            icon: "whatsapp"
            shortcut: "Super+W"
            description: "Chats in the island"
            keywords: ["chat", "messages"]
            unread: root.whatsappUnread
            running: root.whatsappRunning
            onOpenRequested: screen => root.openWhatsApp(screen)
        },
        IslaApp {
            name: "Slack"
            glyph: Theme.glyph.slack
            icon: "slack"
            shortcut: "Super+A"
            description: "Workspaces in the island"
            keywords: ["chat", "messages", "work"]
            unread: root.slackUnread
            running: root.slackRunning
            onOpenRequested: screen => root.openSlack(screen)
        },
        IslaApp {
            name: "Spotify"
            glyph: Theme.glyph.spotify
            icon: "spotify"
            shortcut: "Super+S"
            description: "Music in the island"
            keywords: ["music", "player"]
            running: root.spotifyRunning
            onOpenRequested: screen => root.openSpotify(screen)
        },
        IslaApp {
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

    // Super+I: the expanded Início is the rest form, or the minimal pill.
    function togglePinned() {
        saved.pinned = !saved.pinned;
    }

    // One of the island's settings (the keys above); arrays are copied so
    // the adapter sees a new value.
    function setIslandPref(key, value) {
        const next = Array.isArray(value) ? value.slice() : value;
        if (JSON.stringify(saved[key]) !== JSON.stringify(next))
            saved[key] = next;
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

    // The persisted settings; read them through the properties above and
    // change them through the functions, not directly.
    readonly property IslaSettings saved: IslaSettings {}

    SettingsFile {
        dir: root.stateDir
        adapter: root.saved
    }
}
