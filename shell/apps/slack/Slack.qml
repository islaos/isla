pragma Singleton

// Slack service: the web client as the island's web app, its hosts, counts, workspaces and saved state.

import QtQuick
import QtWebEngine
import Quickshell
import qs.apps.web
import qs.services.state

// Slack for the island: the web client, one page shared by every monitor
// (see WebApp for the page, its profile and what surrounds it). Its links
// are SlackLinks'.
//
// The injected style restyles it into the island's black and the script
// reshapes it (the folding sidebar card, the Home / DMs / Activity tabs and
// the workspace switcher on it, recent conversations in the header while
// folded, the thread as a sheet, the status menu behind the avatar, the
// mouse's side buttons on Slack's history arrows); their partials are under
// web/, in the order below. Slack's own windows (huddles) stay in this
// profile, with the microphone, the camera and screen sharing. Every
// signed-in workspace lives in the one page, Slack's client keeps them all
// connected: SlackView draws their rail from `teams`.
WebApp {
    id: root

    appId: "slack"
    appName: "Slack"
    // ISLA_SLACK_URL loads another page in the same view, e.g. a local file
    // to try the file picker or link handling without Slack.
    home: Quickshell.env("ISLA_SLACK_URL") || "https://app.slack.com/client"
    running: IslaState.slackRunning
    screen: IslaState.slackScreen
    pageState: `window.__islaState = ${JSON.stringify({
        folded: IslaState.slackFolded,
        pillCount: IslaState.slackPillCount,
        channelBanners: IslaState.slackChannelBanners
    })};`
    earlyScript: SlackPage.clientMarker
    styles: ["css/base.css", "css/frame.css", "css/sidebar.css", "css/activity.css", "css/conversation.css", "css/messages.css", "css/thread-sheet.css", "css/menus.css", "css/island.css", "css/motion.css"]
    scripts: ["js/core.js", "js/teams.js", "js/drawer.js", "js/recents.js", "js/status-menu.js", "js/history.js", "js/sync.js", "js/keys.js", "js/start.js"]
    // Huddles need the microphone, the camera and, to share a screen, the
    // desktop (asked after the source is chosen, see chooseDesktopMedia).
    permissions: [WebEnginePermission.PermissionType.Notifications, WebEnginePermission.PermissionType.MediaAudioCapture, WebEnginePermission.PermissionType.MediaVideoCapture, WebEnginePermission.PermissionType.MediaAudioVideoCapture, WebEnginePermission.PermissionType.DesktopVideoCapture, WebEnginePermission.PermissionType.DesktopAudioVideoCapture, WebEnginePermission.PermissionType.ClipboardReadWrite]
    capturesScreen: true
    // A huddle, a canvas or a conversation in a window of its own.
    popupTitle: "Slack window"
    popupSize: Qt.size(520, 680)
    popupGuardsLinks: true

    // What waits: the current workspace's count from the page title plus
    // the mentions in the other signed-in workspaces, which the script
    // reads off the page.
    property int titleCount: 0
    property int othersCount: 0

    // The signed-in workspaces as the script reads them off Slack's own
    // rail ("isla:teams:<json>"), in Slack's order: {id, name, icon (an
    // https image or ""), initials, active, mentions, unread, signedOut}.
    // Slack's one client keeps every workspace connected, so their counts
    // and notifications arrive while another is open; SlackView draws its
    // rail from this when there are several.
    property var teams: []

    // The script reports through console messages: "isla:others:N" for the
    // other workspaces' mentions, "isla:teams:<json>" for the workspaces,
    // "isla:zoom:in|out|reset" for the view, "isla:folded:N" for the
    // sidebar, "isla:pref:<key>:N" for the island toggles in its status
    // menu and "isla:quit" from that menu's Quit.
    onPageMessage: message => {
        let m = /^isla:others:(\d+)$/.exec(message);
        if (m) {
            othersCount = Number(m[1]);
            IslaState.slackUnread = titleCount + othersCount;
            return;
        }
        if (message.startsWith("isla:teams:")) {
            teams = SlackPage.parseTeams(message.slice(11)) ?? teams;
            return;
        }
        m = /^isla:zoom:(in|out|reset)$/.exec(message);
        if (m) {
            IslaState.zoomSlack(m[1]);
            return;
        }
        m = /^isla:folded:([01])$/.exec(message);
        if (m) {
            IslaState.setSlackPref("slackFolded", m[1] === "1");
            return;
        }
        m = /^isla:pref:(pillCount|channelBanners):([01])$/.exec(message);
        if (m) {
            IslaState.setSlackPref(m[1] === "pillCount" ? "slackPillCount" : "slackChannelBanners", m[2] === "1");
            return;
        }
        if (message === "isla:quit")
            IslaState.quitSlack();
    }
    onPageTitle: title => {
        titleCount = SlackPage.titleCount(title);
        IslaState.slackUnread = titleCount + othersCount;
    }
    onPageLoaded: view.runJavaScript(SlackPage.redirectFollower)
    onStopped: {
        titleCount = 0;
        othersCount = 0;
        teams = [];
        IslaState.slackUnread = 0;
    }
    onOpenRequested: IslaState.openSlack()
    onCloseRequested: IslaState.closeSlack()

    function switchTeam(id) {
        if (view !== null && /^[TE][A-Z0-9]+$/.test(id))
            view.runJavaScript(`window.__isla && window.__isla.switchTeam(${JSON.stringify(id)})`);
    }

    // Slack shows "This browser won't be supported" for QtWebEngine's
    // Chromium, judging by the Chrome version in the user agent, so the
    // view reports the installed Chrome's major (ISLA_CHROME_MAJOR, from
    // Nix) when it is newer than the engine's.
    function adjustUserAgent(agent) {
        const major = parseInt(Quickshell.env("ISLA_CHROME_MAJOR") || "0");
        const m = /Chrome\/(\d+)/.exec(agent);
        return m && major > parseInt(m[1]) ? agent.replace(/Chrome\/\d+/, "Chrome/" + major) : agent;
    }

    // Slack lives on app.slack.com, signs in on slack.com and on each
    // workspace's own subdomain: all of them stay in the pill.
    function ownsHost(host) {
        return host === "slack.com" || host.endsWith(".slack.com") || host === homeHost;
    }

    // Slack's own windows, and blank ones the page fills in itself.
    function keepsWindow(url) {
        return url === "" || url === "about:blank" || WebPage.hostOf(url) === homeHost;
    }

    function leavesOnClick(url) {
        return /^https?:/i.test(url) && !ownsHost(WebPage.hostOf(url));
    }

    // The slack: scheme ("open in the desktop app" on the sign-in pages) is
    // dropped, so a sign-in never launches the desktop app.
    function blocksNavigation(url) {
        return /^slack:/i.test(url);
    }

    // While banners for channels are off, a channel message goes straight
    // to the history.
    function isQuiet(notification) {
        return !IslaState.slackChannelBanners && SlackPage.isChannelMessage(notification);
    }

    // Opens a link (see SlackLinks.webUrlOf) in the view, shown on the
    // focused monitor; the page reloads to it. False, with nothing opened,
    // for a link it has no page for.
    function openUrl(link) {
        const target = SlackLinks.webUrlOf(link);
        if (target === "")
            return false;
        if (view !== null)
            view.url = target;
        else
            startUrl = target;
        IslaState.openSlack();
        return true;
    }
}
