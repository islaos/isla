pragma Singleton

// Shell-wide state and actions: open views, app launching, saved settings.

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.services.core
import "steps.js" as Steps
import "migrate.js" as Migrate

// Shell-wide state and actions: where the launcher is open, launching apps,
// and the settings that survive restarts. Windows only read from here.
Singleton {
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
    // Game mode (services/power/GameMode) shows the minimal pill: Pin
    // expanded pill waits under it, untouched.
    property bool gameMode: false
    readonly property bool pinned: saved.pinned && !gameMode
    readonly property bool workspaces: saved.workspaces
    readonly property bool wsNumber: saved.wsNumber
    readonly property bool trackPeek: saved.trackPeek
    // Isla's Spotify app (Spotify.qml, IslaAppList): off, it is inert and
    // hidden, and Media reads MPRIS alone.
    readonly property bool spotifyEnabled: saved.spotifyEnabled
    onSpotifyEnabledChanged: if (!spotifyEnabled) closeSpotify()
    readonly property string sync: saved.sync
    // Keep awake's last duration in minutes (0: until turned off), and
    // what Game mode changed, to put back (GameMode).
    readonly property int keepAwakeFor: saved.keepAwakeFor
    readonly property var gameRestore: saved.gameRestore
    // Every static glance in its first-run order (the pill and Home's
    // grid); a saved order lacks the ones added since it was saved, which
    // join right after the glance before them here (Agents after Home).
    readonly property var glanceNames: ["home", "agents", "calendar", "timer", "media", "lyrics", "weather", "vpn", "tailscale", "focus", "system", "nixos"]
    // Static glances shown nowhere until put in the pill (the concept's
    // Scratchpad: "a glance tile on the hub if pinned"): edit mode lists
    // them after the rest, and once in the pill they show there and on
    // Home's grid.
    readonly property var glanceOptional: ["notes"]
    readonly property var glanceOrder: {
        const order = saved.glanceOrder.slice(), all = glanceNames.concat(glanceOptional);
        all.forEach((name, i) => order.includes(name) || order.splice(i > 0 ? order.indexOf(all[i - 1]) + 1 : 0, 0, name));
        return order;
    }
    // The static glances the user put in the pill; every other one is on
    // Home only. Home, live, temporary glances and Pending always show.
    readonly property var glancePill: saved.glancePill
    // The hub's apps (right click: Pin to / Unpin from the hub), by name, and the glances hidden from it.
    readonly property var hubApps: saved.hubApps
    readonly property var hubGlancesHidden: saved.hubGlancesHidden
    readonly property bool reducedMotion: saved.reducedMotion
    readonly property bool demoHidesMusic: saved.demoHidesMusic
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
    // Slack in the island's look (off: Slack as it ships, see SlackSources).
    readonly property bool slackRestyle: saved.slackRestyle
    // Text size in a web app's view (Slack, WhatsApp, Discord, Telegram,
    // YouTube Music) on top of the monitor scale, changed with Ctrl+= /
    // Ctrl+- / Ctrl+0 there. The view grows with it (WebAppView). Saved as
    // "<appId>Zoom".
    readonly property real slackZoom: saved.slackZoom
    readonly property real whatsappZoom: saved.whatsappZoom
    readonly property real discordZoom: saved.discordZoom
    readonly property real telegramZoom: saved.telegramZoom
    readonly property real ytmusicZoom: saved.ytmusicZoom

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
    // The calendar's choices (IslaSettings' calendar keys, without the
    // prefix), for CalendarStore; changed through setIslandPref.
    readonly property var calendarPrefs: ({ accounts: saved.calendarAccounts, setUp: saved.calendarSetUp, defaultId: saved.calendarDefault, hidden: saved.calendarHidden, shown: saved.calendarShown, colors: saved.calendarColors, labels: saved.calendarLabels })
    // The VPN's provider, NordVPN country/recents and Pritunl profile (Vpn);
    // changed through setIslandPref.
    readonly property string vpnProvider: saved.vpnProvider
    readonly property string vpnCountry: saved.vpnCountry
    readonly property var vpnRecent: saved.vpnRecent
    readonly property string vpnPritunlProfile: saved.vpnPritunlProfile

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/isla"

    // The output that gets the workspace strip: ISLA_PRIMARY_OUTPUT, or
    // Hyprland's first monitor. `-` means none and never asks Hyprland:
    // the lock screen (its own process) sets it, so it never opens the
    // compositor's event stream through here.
    readonly property string primaryScreen: {
        const configured = Quickshell.env("ISLA_PRIMARY_OUTPUT");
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
                root[app + "Screen"] = "";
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

    // WhatsApp keeps running in the background from its first open on, so
    // its notifications arrive, and starts with the island again after a
    // restart; its menu's Quit item (quitWebApp) stops it until the next
    // open.
    readonly property bool whatsappRunning: saved.whatsappRunning
    // Unread chats, from the page title; 0 while WhatsApp is not running.
    property int whatsappUnread: 0

    // Files on `screen` (an output name), or on the focused monitor.
    function openFiles(screen) {
        closeApps("files");
        filesScreen = targetScreen(screen);
    }

    function closeFiles() {
        filesScreen = "";
    }

    function toggleFiles() {
        filesScreen !== "" ? closeFiles() : openFiles();
    }

    function setFilesPref(key, value) {
        setIslandPref(key, value);
    }

    // The calendar app on `screen` (or the focused monitor). `request`
    // (null for none) is what the view shows on open, consumed by it:
    // { day: Date|null, mode: ""|"agenda"|"week"|"month", eventId,
    // compose: ""|"quick"|"form", search }; missing fields are filled.
    function openCalendar(screen, request) {
        closeApps("calendar");
        calendarRequest = request ? Object.assign({ day: null, mode: "", eventId: "", compose: "", search: "" }, request) : null;
        calendarScreen = targetScreen(screen);
    }

    function closeCalendar() {
        calendarScreen = "";
    }

    function toggleCalendar(screen) {
        calendarScreen !== "" ? closeCalendar() : openCalendar(screen, null);
    }

    // Mail on `screen` (or the focused monitor). `request` (null for
    // none) is what MailView shows on open, consumed by it: { account,
    // box, category, query, thread }, all optional.
    function openMail(screen, request) {
        closeApps("mail");
        mailRequest = request ?? null;
        mailScreen = targetScreen(screen);
    }

    function closeMail() {
        mailScreen = "";
    }

    function toggleMail(screen) {
        mailScreen !== "" ? closeMail() : openMail(screen, null);
    }

    // Slack runs in the background like WhatsApp: from its first open on,
    // until its status menu's Quit item (quitWebApp).
    readonly property bool slackRunning: saved.slackRunning
    // Mentions and direct messages waiting, read off the page; 0 while
    // Slack is not running.
    property int slackUnread: 0

    // slackFolded, slackPillCount or slackChannelBanners.
    function setSlackPref(key, value) {
        setIslandPref(key, value);
    }

    // The web apps (WebApp): each runs in the background from its first
    // open on, so its notifications arrive, and starts with the island
    // again after a restart, until its Quit. Saved as "<appId>Running";
    // its view's monitor is "<appId>Screen".
    readonly property var webApps: ["whatsapp", "slack", "discord", "telegram", "ytmusic"]

    // Discord, Telegram and YouTube Music run in the background like
    // WhatsApp (YouTube Music keeps playing). Discord's and Telegram's
    // unread counts are read off the page; 0 while it is not running.
    readonly property bool discordRunning: saved.discordRunning
    property int discordUnread: 0
    readonly property bool telegramRunning: saved.telegramRunning
    property int telegramUnread: 0
    readonly property bool ytmusicRunning: saved.ytmusicRunning

    // A web app (one of webApps) on `screen`, or the focused monitor.
    function openWebApp(appId, screen) {
        closeApps(appId);
        saved[appId + "Running"] = true;
        root[appId + "Screen"] = targetScreen(screen);
    }

    function closeWebApp(appId) {
        root[appId + "Screen"] = "";
    }

    function toggleWebApp(appId) {
        root[appId + "Screen"] !== "" ? closeWebApp(appId) : openWebApp(appId);
    }

    // Stops the background page until the next open.
    function quitWebApp(appId) {
        closeWebApp(appId);
        saved[appId + "Running"] = false;
    }

    // The island's own apps (IslaApp): buttons in the hover panel and
    // launcher results, listed in IslaAppList; one turned off is left out.
    readonly property var apps: appList.apps.filter(a => a.available)
    // The apps with a button in the hub: each one's `inHub` unless pinned or unpinned there.
    readonly property var hubAppList: apps.filter(a => hubApps[a.name] ?? a.inHub)
    readonly property IslaAppList appList: IslaAppList {
        state: root
    }

    function toggleReserve() {
        saved.reserve = !saved.reserve;
    }

    function toggleDnd() {
        saved.dnd = !saved.dnd;
    }

    // Pin expanded pill: the expanded Home is the rest form, or the minimal pill.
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

    // Pins an app to the hub (`on`) or takes it off, whatever its own `inHub` says.
    function setHubApp(name, on) {
        setIslandPref("hubApps", Object.assign({}, hubApps, { [name]: on }));
    }

    // Shows a glance's tile in the hub again, or hides it.
    function setHubGlance(name, shown) {
        const rest = hubGlancesHidden.filter(n => n !== name);
        setIslandPref("hubGlancesHidden", shown ? rest : rest.concat(name));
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
        AppLaunch.run(["hypr-focus-or-launch", ...entry.command]);
    }

    // The persisted settings; read them through the properties above and
    // change them through the functions, not directly.
    readonly property IslaSettings saved: IslaSettings {}
    // The saved settings are in (`settled`); until then `saved` holds the
    // defaults (GameMode waits for it before it restores).
    readonly property SettingsFile file: SettingsFile {
        dir: root.stateDir
        adapter: root.saved
        migrate: Migrate.apply
    }
}
