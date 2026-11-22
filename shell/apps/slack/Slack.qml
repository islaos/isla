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
// mouse's side buttons on Slack's history arrows, the shared zoom keys);
// their partials are under web/, in the order below. Slack's own windows
// (huddles) stay in this profile, with the microphone, the camera and
// screen sharing. Every signed-in workspace lives in the one page, Slack's
// client keeps them all connected: SlackView draws their rail from `teams`.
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
        channelBanners: IslaState.slackChannelBanners,
        // ISLA_SLACK_DEV=1: the selector health check and the huddle test
        // mode (web/js/health/, web/js/calls/) are on.
        dev: Quickshell.env("ISLA_SLACK_DEV") === "1"
    })};`
    // The client marker, and the socket watch behind banner replies.
    earlyScript: SlackPage.clientMarker + SlackReply.capture
    // In cascade order: tokens, Slack's own look reset, the components, the
    // pages, the client's surfaces, the conversation, calls, then the
    // island's own parts, focus and motion, then Demo mode's blur last.
    styles: [
        // system
        "css/system/tokens.css",
        "css/system/base.css",
        "css/system/reset.css",
        // components
        "css/components/buttons.css",
        "css/components/fields.css",
        "css/components/tabs.css",
        "css/components/menus.css",
        "css/components/select-lists.css",
        "css/components/overlays.css",
        "css/components/groups.css",
        "css/components/lists.css",
        "css/components/feedback.css",
        "css/components/tooltips.css",
        // pages
        "css/pages/headers.css",
        "css/pages/unreads.css",
        "css/pages/threads.css",
        "css/pages/explorer.css",
        "css/pages/search.css",
        "css/pages/details/channel-details.css",
        "css/pages/details/channel-members.css",
        "css/pages/dialogs.css",
        "css/pages/confirm.css",
        "css/pages/details/profile.css",
        "css/pages/details/profile-edit.css",
        "css/pages/details/hover-card.css",
        "css/pages/boot.css",
        // client
        "css/client/frame.css",
        "css/client/tab-rail.css",
        "css/client/sidebar.css",
        "css/client/activity.css",
        "css/client/later.css",
        "css/client/card/files.css",
        "css/client/card/filters.css",
        // conversation
        "css/conversation/conversation.css",
        "css/conversation/messages.css",
        "css/conversation/reactions.css",
        "css/conversation/attachments.css",
        "css/conversation/message-actions.css",
        "css/conversation/composer.css",
        "css/conversation/uploads.css",
        "css/conversation/autocomplete.css",
        "css/conversation/emoji-picker.css",
        "css/conversation/emoji-tabs.css",
        // sheets
        "css/client/thread-sheet.css",
        "css/client/switcher.css",
        // calls
        "css/calls/huddle.css",
        "css/calls/huddle-controls.css",
        "css/calls/invite.css",
        "css/calls/window.css",
        // island
        "css/client/island.css",
        "css/client/recents.css",
        "css/client/status-menu.css",
        // last
        "css/system/focus.css",
        "css/system/motion.css",
        // demo mode, after everything so its blur wins (html.isla-demo)
        "css/demo/base.css",
        "css/demo/sidebar.css",
        "css/demo/conversation.css",
        "css/demo/pages.css",
        "css/demo/overlays.css"
    ]
    scripts: [
        "js/core.js",
        "js/teams.js",
        "js/drawer.js",
        "js/recents.js",
        "js/status-menu.js",
        "js/avatar.js",
        "js/conversation.js",
        // layout
        "js/layout/columns.js",
        // perf
        "js/perf/sheets.js",
        "js/perf/selectors.js",
        // motion
        "js/motion/anchor.js",
        "js/motion/overlays.js",
        // calls
        "js/calls/huddle-read.js",
        "js/calls/huddle.js",
        "js/calls/fake-dom.js",
        "js/calls/fake.js",
        // health
        "js/health/hooks.js",
        "js/health/check.js",
        "js/sync.js",
        "js/keys.js",
        "/apps/web/js/zoom.js",
        "/apps/web/js/scrollbars.js",
        "js/start.js"
    ]
    zoom: IslaState.slackZoom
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
    // "isla:folded:N" for the sidebar, "isla:pref:<key>:N" for the island
    // toggles in its status menu, "isla:quit" from that menu's Quit and
    // "isla:huddle:..." for huddles (SlackCalls). With ISLA_SLACK_DEV=1,
    // "isla:health:{"missing":[...]}" names Slack hooks the client lost
    // (web/js/health/), logged for quickshell.log.
    onPageMessage: message => {
        if (message.startsWith("isla:huddle:")) {
            SlackCalls.report(message);
            return;
        }
        if (message.startsWith("isla:health:")) {
            console.warn(`Slack health: hooks missing ${message.slice(12)}`);
            return;
        }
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
            IslaState.quitWebApp("slack");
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
        SlackCalls.reset();
        IslaState.slackUnread = 0;
    }
    onOpenRequested: IslaState.openWebApp("slack")
    onCloseRequested: IslaState.closeWebApp("slack")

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
        IslaState.openWebApp("slack");
        return true;
    }
}
