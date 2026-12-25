// The saved half of IslaState: the island's persisted settings as read-only properties and the functions that change them.

import QtQuick
import Quickshell
import qs.services.core
import qs.services.plugins.registry
import qs.services.state
import "steps.js" as Steps
import "migrate.js" as Migrate

// The first link of IslaState's chain (IslaStateViews, IslaState); read the
// settings through the properties and change them through the functions,
// not through `saved` directly.
Singleton {
    id: root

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
    readonly property string sync: saved.sync
    // Keep awake's last duration in minutes (0: until turned off), and
    // what Game mode changed, to put back (GameMode).
    readonly property int keepAwakeFor: saved.keepAwakeFor
    readonly property var gameRestore: saved.gameRestore
    // Every static glance in its first-run order (the pill and Home's
    // grid); a saved order lacks the ones added since it was saved, which
    // join right after the glance before them here (Calendar after Home).
    readonly property var glanceNames: ["home", "calendar", "timer", "media", "lyrics", "weather", "vpn", "tailscale", "focus", "system", "nixos"].concat(PluginRegistry.names)
    // Static glances shown nowhere until put in the pill (the concept's
    // Scratchpad: "a glance tile on the hub if pinned"): edit mode lists
    // them after the rest, and once in the pill they show there and on
    // Home's grid.
    readonly property var glanceOptional: ["notes"]
    readonly property var glanceOrder: {
        const order = saved.glanceOrder.slice(), all = glanceNames.concat(glanceOptional);
        all.forEach((name, i) => order.includes(name) || order.splice(i > 0 ? order.indexOf(all[i - 1]) + 1 : 0, 0, name));
        // The calendar's glance goes with the app.
        return NixConfig.appsOff.includes("calendar") || saved.appsOff.includes("calendar") ? order.filter(n => n !== "calendar") : order;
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
    readonly property string language: saved.language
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
        saved[appId + "Zoom"] = Steps.zoomed(saved[appId + "Zoom"], step, appId);
    }
    // Files: "list" or "grid", the sort key ("name", "modified", "size",
    // "kind"), its direction, and whether hidden files show.
    readonly property string filesView: saved.filesView
    readonly property string filesSort: saved.filesSort
    readonly property bool filesSortDesc: saved.filesSortDesc
    readonly property bool filesHidden: saved.filesHidden
    // The calendar's choices (IslaSettings' calendar keys, without the
    // prefix), for CalendarStore; changed through setIslandPref.
    readonly property var calendarPrefs: ({
            accounts: saved.calendarAccounts,
            setUp: saved.calendarSetUp,
            defaultId: saved.calendarDefault,
            hidden: saved.calendarHidden,
            shown: saved.calendarShown,
            colors: saved.calendarColors,
            labels: saved.calendarLabels
        })
    // The VPN's provider, NordVPN country/recents and Pritunl profile (Vpn);
    // changed through setIslandPref.
    readonly property string vpnProvider: saved.vpnProvider
    readonly property string vpnCountry: saved.vpnCountry
    readonly property var vpnRecent: saved.vpnRecent
    readonly property string vpnPritunlProfile: saved.vpnPritunlProfile

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/isla"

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
        setIslandPref("hubApps", Object.assign({}, hubApps, {
            [name]: on
        }));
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

    // The persisted settings; read them through the properties above and
    // change them through the functions, not directly.
    readonly property IslaSettings saved: IslaSettings {}
    // The saved settings are in (`settled`); until then `saved` holds the
    // defaults (GameMode waits for it before it restores).
    readonly property SettingsFile file: SettingsFile {
        dir: root.stateDir
        adapter: root.saved
        migrate: Migrate.apply
        locked: NixConfig.settings
    }
}
