// The views half of IslaState: which output each app view and the launcher is open on, and the functions that open and close them.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.services.state

// The third link of IslaState's chain: one view at a time, on the output
// the caller names or the focused monitor.
IslaStateApps {
    id: root

    property bool launcherOpen: false
    // Output name (e.g. "DP-2") the launcher is shown on.
    property string launcherScreen: ""
    // The mode the launcher opened in ("clip" from Super+V), shown without
    // its prefix typed; "" is the field's own pick.
    property string launcherMode: ""
    // The Hyprland address of the window that had the keyboard when the
    // launcher opened: a pick pastes into it (Paste). Empty when one of
    // Isla's own surfaces had it (an app view, the panel): Hyprland's
    // active window is then still the last real one, which the user was
    // not typing in, so a pick only copies.
    property string launcherWindow: ""
    // Typed var: qmllint reads Qt.application as QQmlApplication, without
    // the `state` QtQuick adds.
    readonly property var qtApp: Qt.application
    // Output the Spotify app view is open on; empty when closed.
    property string spotifyScreen: ""
    // Output the WhatsApp view is open on; empty when closed.
    property string whatsappScreen: ""
    // Output the Files view is open on; empty when closed.
    property string filesScreen: ""
    // The height of its list rows in a folder with previews (row-size.js).
    readonly property int filesRowHeight: saved.filesRowHeight
    // Output the Slack view is open on; empty when closed.
    property string slackScreen: ""
    // Output the Discord view is open on; empty when closed.
    property string discordScreen: ""
    // Output the Telegram view is open on; empty when closed.
    property string telegramScreen: ""
    // Output the YouTube Music view is open on; empty when closed.
    property string ytmusicScreen: ""
    // Output the calendar app is open on; empty when closed. The request
    // it consumes on open (openCalendar), or null.
    property string calendarScreen: ""
    property var calendarRequest: null
    // Output the Mail app is open on; empty when closed. The request it
    // consumes on open (openMail), or null; MailStore's watched unread.
    property string mailScreen: ""
    property var mailRequest: null
    property int mailUnread: 0

    // An app turned off closes at once.
    onAppsEnabledChanged: {
        for (const name of ["spotify", "files", "calendar", "mail"].concat(webApps))
            if (!appsEnabled[name])
                root[name + "Screen"] = ""; // i18n: not text
    }
    // The output that gets the workspace strip: ISLA_PRIMARY_OUTPUT, or
    // Hyprland's first monitor. `-` means none and never asks Hyprland:
    // the lock screen (its own process) sets it, so it never opens the
    // compositor's event stream through here.
    readonly property string primaryScreen: {
        const configured = Quickshell.env("ISLA_PRIMARY_OUTPUT"); // i18n: not text
        if (configured)
            return configured === "-" ? "" : configured;
        let first = null;
        for (const m of Hyprland.monitors.values)
            if (first === null || m.id < first.id)
                first = m;
        return first ? first.name : "";
    }

    // On `screen` (an output name) when the caller knows it, as the hover
    // panel does, else on the focused monitor; in `mode` when given.
    function openLauncher(screen, mode) {
        launcherWindow = Hyprland.activeToplevel && qtApp.state !== Qt.ApplicationActive ? String(Hyprland.activeToplevel.address) : "";
        launcherMode = mode || "";
        launcherScreen = targetScreen(screen);
        closeApps("");
        launcherOpen = true;
    }

    // Closes the launcher and every app view but `keep` ("spotify",
    // "files", "calendar", "mail", "settings" or one of webApps): one view
    // at a time. Apps kept outside this file (SettingsApp) follow
    // appsClosing.
    signal appsClosing(string keep)
    function closeApps(keep) {
        launcherOpen = false;
        appsClosing(keep);
        for (const app of ["spotify", "files", "calendar", "mail"].concat(webApps))
            if (app !== keep)
                root[app + "Screen"] = ""; // i18n: not text
    }

    function closeLauncher() {
        launcherOpen = false;
    }

    function toggleLauncher() {
        launcherOpen ? closeLauncher() : openLauncher();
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
        if (!spotifyEnabled)
            return;
        closeApps("spotify");
        spotifyScreen = targetScreen(screen);
    }

    function closeSpotify() {
        spotifyScreen = "";
    }

    function toggleSpotify() {
        spotifyScreen !== "" ? closeSpotify() : openSpotify();
    }

    // The web apps (WebApp): each runs in the background from its first
    // open on, so its notifications arrive, and starts with the island
    // again after a restart, until its Quit. Saved as "<appId>Running";
    // its view's monitor is "<appId>Screen".
    readonly property var webApps: ["whatsapp", "slack", "discord", "telegram", "ytmusic"]
}
