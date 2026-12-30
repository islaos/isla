pragma Singleton

// Shell-wide state and actions: open views, app launching, saved settings.

import QtQuick
import qs.services.core
import "apps"
import "base"

// Shell-wide state and actions: where the launcher is open, launching apps,
// and the settings that survive restarts. Windows only read from here. The
// settings live in IslaStateSettings and the views in IslaStateViews; this
// last link adds the apps and their launching.
IslaStateViews {
    id: root

    // WhatsApp keeps running in the background from its first open on, so
    // its notifications arrive, and starts with the island again after a
    // restart; its menu's Quit item (quitWebApp) stops it until the next
    // open.
    readonly property bool whatsappRunning: saved.whatsappRunning && appsEnabled.whatsapp
    // Unread chats, from the page title; 0 while WhatsApp is not running.
    property int whatsappUnread: 0

    // Files on `screen` (an output name), or on the focused monitor.
    function openFiles(screen) {
        // Only Nix takes the file picker and folder handler away: the
        // Settings switch hides the app (toggleFiles).
        if (appsOffByNix.includes("files"))
            return;
        closeApps("files");
        filesScreen = targetScreen(screen);
    }

    function closeFiles() {
        filesScreen = "";
    }

    function toggleFiles() {
        if (filesScreen !== "")
            closeFiles();
        else if (appsEnabled.files)
            openFiles();
    }

    function setFilesPref(key, value) {
        setIslandPref(key, value);
    }

    // The calendar app on `screen` (or the focused monitor). `request`
    // (null for none) is what the view shows on open, consumed by it:
    // { day: Date|null, mode: ""|"agenda"|"week"|"month", eventId,
    // compose: ""|"quick"|"form", search }; missing fields are filled.
    function openCalendar(screen, request) {
        if (!appsEnabled.calendar)
            return;
        closeApps("calendar");
        calendarRequest = request ? Object.assign({
            day: null,
            mode: "",
            eventId: "",
            compose: "",
            search: ""
        }, request) : null;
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
        if (!appsEnabled.mail)
            return;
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
    readonly property bool slackRunning: saved.slackRunning && appsEnabled.slack
    // Mentions and direct messages waiting, read off the page; 0 while
    // Slack is not running.
    property int slackUnread: 0

    // slackFolded, slackPillCount or slackChannelBanners.
    function setSlackPref(key, value) {
        setIslandPref(key, value);
    }

    // Discord, Telegram and YouTube Music run in the background like
    // WhatsApp (YouTube Music keeps playing). Discord's and Telegram's
    // unread counts are read off the page; 0 while it is not running.
    readonly property bool discordRunning: saved.discordRunning && appsEnabled.discord
    property int discordUnread: 0
    readonly property bool telegramRunning: saved.telegramRunning && appsEnabled.telegram
    property int telegramUnread: 0
    readonly property bool ytmusicRunning: saved.ytmusicRunning && appsEnabled.ytmusic

    // A web app (one of webApps) on `screen`, or the focused monitor.
    function openWebApp(appId, screen) {
        if (!appsEnabled[appId])
            return;
        closeApps(appId);
        saved[appId + "Running"] = true; // i18n: not text
        root[appId + "Screen"] = targetScreen(screen); // i18n: not text
    }

    function closeWebApp(appId) {
        root[appId + "Screen"] = ""; // i18n: not text
    }

    function toggleWebApp(appId) {
        root[appId + "Screen"] !== "" ? closeWebApp(appId) : openWebApp(appId); // i18n: not text
    }

    // Stops the background page until the next open.
    function quitWebApp(appId) {
        closeWebApp(appId);
        saved[appId + "Running"] = false; // i18n: not text
    }

    // The island's own apps (IslaApp): buttons in the hover panel and
    // launcher results, listed in IslaAppList; one turned off is left out.
    readonly property var apps: appList.apps.filter(a => a.available)
    // The apps with a button in the hub: each one's `inHub` unless pinned or unpinned there.
    readonly property var hubAppList: apps.filter(a => hubApps[a.name] ?? a.inHub)
    readonly property IslaAppList appList: IslaAppList {
        state: root
    }

    // Focuses the app's existing window, or starts it, through
    // isla-launch (packages/isla-launch). The
    // entry's command is its Exec split into words, field codes removed;
    // a terminal app runs in the default terminal.
    function launch(entry) {
        focusOrLaunch(entry);
        closeLauncher();
    }

    function focusOrLaunch(entry) {
        const terminal = entry.runInTerminal ? ["xdg-terminal-exec"] : [];
        AppLaunch.run(["isla-launch", ...terminal, ...entry.command]);
    }
}
