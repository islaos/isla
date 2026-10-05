pragma Singleton

// Slack service: the shared web client page, its injected style and script, counts and workspaces.

import QtQuick
import QtQuick.Dialogs
import QtWebEngine
import Quickshell
import Quickshell.Io
import qs.apps.files
import qs.apps.whatsapp
import qs.services.state

// Slack for the island: the web client, one page shared by every monitor,
// built like the WhatsApp view (see WhatsApp.qml, whose page helpers and
// island palette it reuses).
//
// The WebEngineView is created the first time a monitor shows Slack
// (`attach`) and lives until Quit; showing it on another monitor moves the
// same view there. Its profile is persistent: the login of every workspace,
// the cache and the granted permissions live in $XDG_DATA_HOME/isla/slack.
//
// Around the page: isla.css restyles it into the island's black and
// isla.js reshapes it (the folding sidebar card, the Home / DMs / Activity
// tabs and the workspace switcher on it, recent conversations in the header
// while folded, the thread as a sheet, the status menu behind the avatar,
// the mouse's side buttons on Slack's history arrows).
// Page notifications go to the island, attachments open the island's
// picker, links leave for the default browser, and Slack's own windows
// (huddles) stay in this profile, with the microphone, the camera and
// screen sharing (chooseDesktopMedia). Every signed-in workspace lives in
// the one page, Slack's client keeps them all connected: SlackView draws
// their rail from `teams`.
Singleton {
    id: root

    // ISLA_SLACK_URL loads another page in the same view, e.g. a local file
    // to try the file picker or link handling without Slack.
    readonly property url home: Quickshell.env("ISLA_SLACK_URL") || "https://app.slack.com/client"
    readonly property string homeHost: WhatsApp.hostOf(home)

    readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/isla/slack"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/slack"

    property WebEngineView view: null
    property WebEngineProfile profile: null
    // What the page loads first instead of `home`: a link opened (openUrl)
    // before the page existed.
    property string startUrl: ""

    readonly property string stylesheet: cssFile.loaded ? cssFile.text() : ""
    readonly property string behavior: jsFile.loaded ? jsFile.text() : ""
    readonly property bool sourcesLoaded: cssFile.loaded && jsFile.loaded

    // File dialogs, as in WhatsApp.qml: the docked picker answers opens
    // (pickRequest), Isla Files' picker saves and folder uploads, the
    // desktop's dialog everything while isla-files is missing (pendingFile
    // for the last two).
    property FileDialogRequest pendingFile: null
    property FileDialogRequest pickRequest: null
    readonly property bool pickMultiple: pickRequest !== null && pickRequest.mode === FileDialogRequest.FileModeOpenMultiple
    property bool failed: false

    // Slack shows "This browser won't be supported" for QtWebEngine's
    // Chromium, judging by the Chrome version in the user agent, so the
    // view reports the installed Chrome's major (ISLA_CHROME_MAJOR, from
    // Nix) when it is newer than the engine's.
    function slackUserAgent(agent) {
        const major = parseInt(Quickshell.env("ISLA_CHROME_MAJOR") || "0");
        const m = /Chrome\/(\d+)/.exec(agent);
        return m && major > parseInt(m[1]) ? agent.replace(/Chrome\/\d+/, "Chrome/" + major) : agent;
    }

    function attach(frame) {
        Files.start();
        if (profile === null) {
            profile = prototype.createObject(root).instance();
            profile.httpUserAgent = slackUserAgent(WhatsApp.chromeUserAgent(profile.httpUserAgent));
            profile.presentNotification.connect(present);
            profile.downloadRequested.connect(download => download.accept());
            grantNotifications();
        }
        if (view === null)
            view = viewComponent.createObject(frame);
        else if (view.parent !== frame)
            view.parent = frame;
        return view;
    }

    function reload() {
        failed = false;
        if (view !== null)
            view.reload();
    }

    // Slack lives on app.slack.com, signs in on slack.com and on each
    // workspace's own subdomain: all of them stay in the pill.
    function isSlackHost(host) {
        return host === "slack.com" || host.endsWith(".slack.com") || host === homeHost;
    }

    // isla.js with the saved state in front (see WhatsApp.qml).
    function behaviorSource() {
        if (behavior === "")
            return "";
        const state = {
            folded: IslaState.slackFolded,
            pillCount: IslaState.slackPillCount,
            channelBanners: IslaState.slackChannelBanners
        };
        return `window.__islaState = ${JSON.stringify(state)};\n${behavior}`;
    }

    // Marks the web client itself (html.isla-client) from the first frame:
    // isla.css restyles the client and gives the sign-in pages, which
    // Slack draws dark on a transparent page, a white one.
    readonly property string clientMarker: `(() => {
    const mark = () => document.documentElement.classList.toggle("isla-client", location.hostname === "app.slack.com" && location.pathname.startsWith("/client"));
    if (document.documentElement)
        mark();
    else
        new MutationObserver((_, observer) => {
            if (document.documentElement) {
                observer.disconnect();
                mark();
            }
        }).observe(document, { childList: true });
})();`

    // Slack's "Launching <workspace>" page, which archives, profile and
    // file links pass through on their way to the desktop app (its
    // slack:// hand-off goes nowhere here): takes its "use Slack in your
    // browser" link at once, as a click on it would, so every such link
    // lands in the client. Run after each load: the user scripts do not
    // reach that page.
    readonly property string redirectFollower: `(() => {
    if (!document.querySelector("[data-qa=ssb_redirect_loading_page]"))
        return;
    const follow = () => {
        const link = [...document.querySelectorAll("[data-qa=loading_messages] a")].find(a => a.origin === location.origin && /^\\/(messages|client)\\//.test(a.pathname));
        if (link)
            link.click();
        return !!link;
    };
    if (follow())
        return;
    const observer = new MutationObserver(() => {
        if (follow())
            observer.disconnect();
    });
    observer.observe(document.body, { childList: true, subtree: true });
    setTimeout(() => observer.disconnect(), 15000);
})();`

    function userScripts() {
        const styles = clientMarker + WhatsApp.styleScript("isla-css", stylesheet) + WhatsApp.styleScript("isla-colors", WhatsApp.paletteCss);
        const scripts = [];
        for (const point of [WebEngineScript.DocumentCreation, WebEngineScript.DocumentReady]) {
            const script = WebEngine.script();
            script.name = point === WebEngineScript.DocumentCreation ? "isla-early" : "isla-ready";
            script.sourceCode = point === WebEngineScript.DocumentReady ? styles + behaviorSource() : styles;
            script.injectionPoint = point;
            script.worldId = WebEngineScript.MainWorld;
            script.runsOnSubFrames = false;
            scripts.push(script);
        }
        return scripts;
    }

    function restyle() {
        if (view === null)
            return;
        view.userScripts.collection = userScripts();
        view.runJavaScript(WhatsApp.styleScript("isla-css", stylesheet) + WhatsApp.styleScript("isla-colors", WhatsApp.paletteCss));
    }

    function rerunBehavior() {
        if (view === null)
            return;
        view.userScripts.collection = userScripts();
        if (!view.loading && behavior !== "")
            view.runJavaScript(behaviorSource());
    }

    // What waits: the current workspace's count from the page title
    // ("general (Channel) - Team - 3 new items - Slack": the segment before
    // the client name, when it starts with a number) plus the mentions in
    // the other signed-in workspaces, which isla.js reads off the page.
    property int titleCount: 0
    property int othersCount: 0

    function readTitle(title) {
        const parts = String(title).split(" - ");
        const m = parts.length >= 3 ? /^(\d+)\s+\D/.exec(parts[parts.length - 2].trim()) : null;
        titleCount = m ? Number(m[1]) : 0;
        IslaState.slackUnread = titleCount + othersCount;
    }

    // The signed-in workspaces as isla.js reads them off Slack's own rail
    // ("isla:teams:<json>"), in Slack's order: {id, name, icon (an https
    // image or ""), initials, active, mentions, unread, signedOut}. Slack's
    // one client keeps every workspace connected, so their counts and
    // notifications arrive while another is open; SlackView draws its rail
    // from this when there are several.
    property var teams: []

    function readTeams(json) {
        let list;
        try {
            list = JSON.parse(json);
        } catch (e) {
            return;
        }
        if (!Array.isArray(list))
            return;
        teams = list.filter(t => t && /^[TE][A-Z0-9]+$/.test(t.id)).map(t => ({
                    id: t.id,
                    name: String(t.name || ""),
                    icon: /^https:\/\//.test(t.icon) ? t.icon : "",
                    initials: String(t.initials || "").slice(0, 2),
                    active: t.active === true,
                    mentions: Math.max(0, Number(t.mentions) || 0),
                    unread: t.unread === true,
                    signedOut: t.signedOut === true
                }));
    }

    function switchTeam(id) {
        if (view !== null && /^[TE][A-Z0-9]+$/.test(id))
            view.runJavaScript(`window.__isla && window.__isla.switchTeam(${JSON.stringify(id)})`);
    }

    // isla.js reports through console messages: "isla:folded:N" for the
    // sidebar, "isla:others:N" for the other workspaces' mentions,
    // "isla:teams:<json>" for the workspaces (readTeams), "isla:pref:
    // <key>:N" for the island toggles in its status menu and "isla:quit"
    // from that menu's Quit.
    function pageMessage(message) {
        let m = /^isla:others:(\d+)$/.exec(message);
        if (m) {
            othersCount = Number(m[1]);
            IslaState.slackUnread = titleCount + othersCount;
            return;
        }
        if (message.startsWith("isla:teams:")) {
            readTeams(message.slice(11));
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

    readonly property bool running: IslaState.slackRunning
    onRunningChanged: {
        if (!running && view !== null) {
            answerPick(null);
            view.destroy();
            view = null;
            failed = false;
            titleCount = 0;
            othersCount = 0;
            teams = [];
            IslaState.slackUnread = 0;
        }
    }

    onStylesheetChanged: restyle()
    onBehaviorChanged: rerunBehavior()

    readonly property string paletteCss: WhatsApp.paletteCss
    onPaletteCssChanged: restyle()

    // The running page already knows; the next load must too.
    readonly property var savedState: [IslaState.slackFolded, IslaState.slackPillCount, IslaState.slackChannelBanners]
    onSavedStateChanged: {
        if (view !== null)
            view.userScripts.collection = userScripts();
    }

    function openExternally(url) {
        Quickshell.execDetached(["xdg-open", String(url)]);
    }

    // The web client's page for a link the desktop app would take, "" for
    // anything else. The slack:// deep links: open, channel (Slack's own
    // permalinks send slack://channel?team=&id=&message=&thread_ts=&host=),
    // user (that person's profile, where Message starts the DM) and app,
    // with team and id; anything else opens the team's client. Slack's
    // https links (isSlackLink) load as they are.
    function webUrlOf(link) {
        const s = String(link).trim();
        const m = /^slack:(?:\/\/)?([^?#]*)\??([^#]*)/i.exec(s);
        if (m === null)
            return isSlackLink(s) ? s : "";
        const q = WhatsApp.queryOf(m[2]);
        const safe = v => /^[A-Za-z0-9]+$/.test(v || "") ? v : "";
        const path = m[1].split("/").filter(p => p !== "");
        const action = (path[0] || "").toLowerCase();
        // slack://T123/magic-login/..., the sign-in links' form.
        const team = safe(q.team) || (/^[TE][A-Z0-9]+$/.test(path[0] || "") ? path[0] : "");
        const id = safe(q.id);
        const client = "https://app.slack.com/client" + (team ? "/" + team : "");
        if (action === "channel" && id) {
            const ts = v => /^\d+\.\d+$/.test(v || "") ? v : "";
            const thread = ts(q.thread_ts);
            const message = ts(q.message) || thread;
            // The path Slack's "use Slack in your browser" takes.
            if (message !== "")
                return "https://app.slack.com/messages/" + id + "/p" + message.replace(".", "") + (thread ? "?thread_ts=" + thread : "");
            return client + "/" + id;
        }
        if (action === "user" && id)
            return "https://app.slack.com/team/" + id;
        if (action === "app" && id)
            return "https://slack.com/app_redirect?app=" + id + (team ? "&team=" + team : "");
        return client;
    }

    // A Slack web link the client opens in the view: a workspace's
    // conversations, messages, files and profiles, not its sign-in, help
    // or marketing pages.
    function isSlackLink(url) {
        const m = /^https:\/\/([^/?#]+)(\/[^?#]*)?/i.exec(String(url));
        if (m === null || !(m[1].toLowerCase() === "slack.com" || m[1].toLowerCase().endsWith(".slack.com")) || /^(api|status|docs|slackhq)\./i.test(m[1]))
            return false;
        return /^\/(archives|messages|client|app_redirect|team|files)(\/|$)/.test(m[2] || "/");
    }

    // Opens a link (see webUrlOf) in the view, shown on the focused
    // monitor; the page reloads to it. False, with nothing opened, for a
    // link it has no page for.
    function openUrl(link) {
        const target = webUrlOf(link);
        if (target === "")
            return false;
        if (view !== null)
            view.url = target;
        else
            startUrl = target;
        IslaState.openSlack();
        return true;
    }

    // window.open from the page. Slack's own windows (a huddle, a canvas or
    // a conversation opened in a window of its own) must stay in this
    // profile and keep their opener, so they get a window here; a blank
    // one is a window the page fills in itself. Anything else is a link
    // for the default browser.
    function openWindow(request) {
        const url = String(request.requestedUrl);
        if (url !== "" && url !== "about:blank" && WhatsApp.hostOf(url) !== homeHost) {
            openExternally(url);
            return;
        }
        const geometry = request.requestedGeometry;
        const popup = popupComponent.createObject(root, {
            implicitWidth: geometry.width > 0 ? geometry.width : 520,
            implicitHeight: geometry.height > 0 ? geometry.height : 680
        });
        request.openIn(popup.page);
    }

    // Main-frame navigation. Link clicks off Slack go to the browser; the
    // slack: scheme ("open in the desktop app" on the sign-in pages) is
    // dropped, so a sign-in never launches the desktop app.
    function navigate(request) {
        if (!request.isMainFrame)
            return;
        const url = String(request.url);
        if (/^slack:/i.test(url)) {
            request.reject();
            return;
        }
        if (request.navigationType === WebEngineNavigationRequest.LinkClickedNavigation && /^https?:/i.test(url) && !isSlackHost(WhatsApp.hostOf(url))) {
            request.reject();
            openExternally(url);
        }
    }

    // The page's notifications become the island's, through
    // org.freedesktop.Notifications. The desktop-entry hint names Isla's
    // own Slack, so a click opens it rather than raising the desktop
    // client's window. While banners for channels are off, a channel
    // message goes straight to the history (x-isla-quiet).
    function present(notification) {
        const quiet = !IslaState.slackChannelBanners && isChannelMessage(notification);
        const command = ["notify-send", "--app-name=Slack", "--hint=string:desktop-entry:isla-slack", "--action=default=Open"];
        if (quiet)
            command.push("--hint=boolean:x-isla-quiet:true");
        const sender = notifier.createObject(root, {
            notification: notification,
            command: command.concat(["--", notification.title, notification.message])
        });
        sender.running = true;
        notification.show();
    }

    // Slack titles a channel message "New message in #channel" ("New
    // thread message in", "[team] in #channel" with several workspaces)
    // and a direct one "New message from Name"; its tag carries no
    // conversation id. A message that names someone (@) still banners:
    // a mention is why channel messages usually notify at all. English
    // titles only; other languages always banner.
    function isChannelMessage(notification) {
        const title = notification.title;
        const inChannel = /^New (thread )?message in /.test(title) || /^\[[^\]]+\] in /.test(title);
        return inChannel && !notification.message.includes("@");
    }

    function answerFile(files) {
        const request = pendingFile;
        pendingFile = null;
        if (request === null)
            return;
        if (files === null)
            request.dialogReject();
        else
            request.dialogAccept(files.map(url => decodeURIComponent(String(url).replace(/^file:\/\//, ""))));
    }

    function answerPick(paths) {
        const request = pickRequest;
        pickRequest = null;
        if (request === null)
            return;
        if (paths === null)
            request.dialogReject();
        else
            request.dialogAccept(paths);
    }

    function openFileDialog(request) {
        request.accepted = true;
        if (pendingFile !== null)
            answerFile(null);
        if (pickRequest !== null)
            answerPick(null);
        const open = request.mode === FileDialogRequest.FileModeOpen || request.mode === FileDialogRequest.FileModeOpenMultiple;
        if (open && Files.available) {
            pickRequest = request;
            return;
        }
        pendingFile = request;
        // Saves and folder uploads: Isla Files' own picker, Slack back
        // after it.
        if (Files.available && (request.mode === FileDialogRequest.FileModeSave || request.mode === FileDialogRequest.FileModeUploadFolder)) {
            Files.pickLocal(WhatsApp.localPickSpec(request, IslaState.slackScreen, "slack"), paths => {
                if (root.pendingFile !== request)
                    return;
                root.pendingFile = null;
                if (paths === null)
                    request.dialogReject();
                else
                    request.dialogAccept(paths);
            });
            return;
        }
        if (request.mode === FileDialogRequest.FileModeUploadFolder) {
            folderDialog.open();
            return;
        }
        fileDialog.fileMode = request.mode === FileDialogRequest.FileModeSave ? FileDialog.SaveFile : request.mode === FileDialogRequest.FileModeOpenMultiple ? FileDialog.OpenFiles : FileDialog.OpenFile;
        fileDialog.nameFilters = WhatsApp.nameFilters(request.acceptedMimeTypes);
        if (request.mode === FileDialogRequest.FileModeSave && request.defaultFileName)
            fileDialog.selectedFile = "file://" + request.defaultFileName;
        fileDialog.open();
    }

    // Huddles need the microphone, the camera and, to share a screen, the
    // desktop (asked after the source is chosen, see chooseDesktopMedia).
    // Granted to Slack's own hosts only; the profile remembers the answer.
    function answerPermission(permission) {
        const wanted = [WebEnginePermission.PermissionType.Notifications, WebEnginePermission.PermissionType.MediaAudioCapture, WebEnginePermission.PermissionType.MediaVideoCapture, WebEnginePermission.PermissionType.MediaAudioVideoCapture, WebEnginePermission.PermissionType.DesktopVideoCapture, WebEnginePermission.PermissionType.DesktopAudioVideoCapture, WebEnginePermission.PermissionType.ClipboardReadWrite];
        if (wanted.includes(permission.permissionType) && isSlackHost(WhatsApp.hostOf(permission.origin)))
            permission.grant();
        else
            permission.deny();
    }

    // getDisplayMedia, a huddle's screen share. On Wayland Chromium captures
    // through the xdg-desktop-portal ScreenCast and PipeWire: the request
    // lists one placeholder screen and no real windows, and the portal's
    // own picker (hyprland-share-picker: a screen, a window or a region)
    // chooses once capture starts, after the DesktopVideoCapture grant.
    // The island's view sits on the overlay layer above that picker and
    // holds the keyboard, so it closes first; the page keeps running and
    // so does the share. No system audio: QtWebEngine captures desktop
    // audio on Windows only.
    function chooseDesktopMedia(request) {
        const screens = request.screensModel;
        if (screens.rowCount() === 0) {
            request.cancel();
            return;
        }
        IslaState.closeSlack();
        request.selectScreen(screens.index(0, 0));
    }

    // Slack asks for notifications from a banner over the sidebar and stays
    // silent until Notification.permission is "granted"; the app's origin
    // is granted up front, before the page loads (as WhatsApp's is).
    function grantNotifications() {
        const permission = profile.queryPermission(home, WebEnginePermission.PermissionType.Notifications);
        if (permission.state !== WebEnginePermission.State.Granted)
            permission.grant();
    }

    Component {
        id: prototype

        WebEngineProfilePrototype {
            storageName: "slack"
            persistentStoragePath: root.dataDir
            cachePath: root.cacheDir
            httpCacheType: WebEngineProfile.DiskHttpCache
            persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
            persistentPermissionsPolicy: WebEngineProfile.StoreOnDisk
        }
    }

    Component {
        id: viewComponent

        WebEngineView {
            id: page

            anchors.fill: parent
            zoomFactor: parent && parent.webZoom ? parent.webZoom : 1
            backgroundColor: "#000000"
            profile: root.profile

            onPermissionRequested: permission => root.answerPermission(permission)
            onFileDialogRequested: request => root.openFileDialog(request)
            onNewWindowRequested: request => root.openWindow(request)
            onNavigationRequested: request => root.navigate(request)
            onFullScreenRequested: request => request.reject()
            onDesktopMediaRequested: request => root.chooseDesktopMedia(request)
            settings.screenCaptureEnabled: true
            onJavaScriptConsoleMessage: (level, message, line, source) => root.pageMessage(message)
            onTitleChanged: root.readTitle(title)
            onLoadingChanged: request => {
                if (request.status === WebEngineView.LoadFailedStatus && request.errorCode !== -3)
                    root.failed = true;
                else if (request.status === WebEngineView.LoadSucceededStatus) {
                    root.failed = false;
                    runJavaScript(root.redirectFollower);
                }
            }

            Component.onCompleted: {
                userScripts.collection = root.userScripts();
                url = root.startUrl || root.home;
                root.startUrl = "";
            }

            // The mouse's side buttons press Slack's history arrows (see
            // isla.js; Alt+Left and Alt+Right are Slack's own). The engine
            // never hands them to the page, so a layer over it takes them,
            // and only them: every other button reaches the page.
            Item {
                anchors.fill: parent
                z: 1

                TapHandler {
                    acceptedButtons: Qt.BackButton | Qt.ForwardButton
                    onTapped: (eventPoint, button) => page.runJavaScript(button === Qt.BackButton ? "window.__isla?.back()" : "window.__isla?.forward()")
                }
            }
        }
    }

    // A window Slack opened for itself, floating (Hyprland centers it by
    // its title).
    Component {
        id: popupComponent

        FloatingWindow {
            id: popup

            property alias page: popupView

            title: "Slack window"
            color: "#000000"
            visible: true
            onVisibleChanged: {
                if (!visible)
                    popup.destroy();
            }

            WebEngineView {
                id: popupView

                anchors.fill: parent
                backgroundColor: "#000000"
                profile: root.profile

                onPermissionRequested: permission => root.answerPermission(permission)
                onDesktopMediaRequested: request => root.chooseDesktopMedia(request)
                settings.screenCaptureEnabled: true
                onNewWindowRequested: request => root.openWindow(request)
                onNavigationRequested: request => root.navigate(request)
                onFullScreenRequested: request => request.accept()
                onJavaScriptConsoleMessage: (level, message, line, source) => {}
                onWindowCloseRequested: popup.visible = false
            }
        }
    }

    FileView {
        id: cssFile

        path: Quickshell.shellPath("apps/slack/web/isla.css")
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: jsFile

        path: Quickshell.shellPath("apps/slack/web/isla.js")
        watchChanges: true
        onFileChanged: reload()
    }

    FileDialog {
        id: fileDialog

        parentWindow: root.view ? root.view.Window.window : null
        onAccepted: root.answerFile(selectedFiles)
        onRejected: root.answerFile(null)
    }

    FolderDialog {
        id: folderDialog

        parentWindow: root.view ? root.view.Window.window : null
        onAccepted: root.answerFile([selectedFolder])
        onRejected: root.answerFile(null)
    }

    Component {
        id: notifier

        Process {
            id: sender

            property WebEngineNotification notification

            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "default" && sender.notification) {
                        IslaState.openSlack();
                        sender.notification.click();
                    }
                    sender.destroy();
                }
            }
        }
    }
}
