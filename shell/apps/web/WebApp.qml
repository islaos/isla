pragma ComponentBehavior: Bound

// Base of the island's web app services: one shared page, its profile, injected style and script, and link policy.
import QtQuick
import QtWebEngine
import Quickshell
import qs.apps.files
import qs.apps.web.notify
import qs.services.core
import qs.services.demo
import qs.services.privacy.grants

// One web app in the island (WhatsApp.qml, Slack.qml are singletons built
// on this): the page, shared by every monitor, and the profile under it.
// The app sets who it is, handles the signals and overrides the policy
// functions (ownsHost ... adjustUserAgent) where it differs.
//
// The WebEngineView (AppWebView) is created the first time a monitor shows
// the app (`attach`) and lives until Quit (`running` false); showing it on
// another monitor moves the same view there, so the page never reloads on a
// toggle and the site never sees a second tab. Its profile is persistent:
// logins, cache and granted permissions live in $XDG_DATA_HOME/isla/<appId>.
//
// Around the page: the app's CSS and JS partials (WebSources) are injected
// into every load with the island palette (PagePalette), page notifications
// go to the island and answer replies from it (PageNotifier, PageReplies),
// file dialogs to the island's pickers (FileRequests), and links off the
// app leave for the default browser.
Singleton {
    id: root

    // Who the app is: its storage, web/ folder and desktop entry
    // (isla-<appId>), and the name its notifications carry.
    property string appId
    property string appName
    property url home
    // Opened before and not quit (IslaState); the monitor it is open on.
    property bool running
    property string screen
    // JS run before the behavior on every load: the saved state it reads.
    property string pageState
    // JS run from the first frame on, before the styles.
    property string earlyScript
    // The partials under web/, in order (WebSources).
    property list<string> styles
    property list<string> scripts
    // What the page may use, for its own hosts (ownsHost).
    property list<int> permissions
    // Screen sharing (getDisplayMedia) in the page and its windows.
    property bool capturesScreen: false
    // The windows it opens (AppPopup): title, default size, and whether
    // their links follow `navigate` as the page's do.
    property string popupTitle
    property size popupSize
    property bool popupGuardsLinks: false
    // Text size on top of the monitor scale (IslaState's saved zoom for
    // this app); the view grows with it (WebAppView).
    property real zoom: 1
    // Cookies (the sign-in) saved in the profile across restarts. Off,
    // they live in memory only, for as long as Quickshell runs: the
    // account is signed in again after each restart, and the Cookies file
    // a saving profile left is removed (Chromium no longer opens it).
    property bool keepsCookies: true

    readonly property string homeHost: WebPage.hostOf(home)
    readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/isla/" + appId
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/" + appId

    // The page, once some monitor has shown it, and its profile.
    property WebEngineView view: null
    property WebEngineProfile profile: null
    // What the page loads first instead of `home`: a link opened (openUrl)
    // before the page existed.
    property string startUrl: ""
    // The last load of the page failed (offline, DNS); the view offers a
    // retry.
    property bool failed: false

    readonly property string stylesheet: sources.stylesheet
    readonly property string behavior: sources.behavior
    readonly property bool sourcesLoaded: sources.loaded
    readonly property alias files: fileRequests
    readonly property alias pendingFile: fileRequests.pendingFile
    readonly property alias pickRequest: fileRequests.pickRequest
    readonly property alias pickMultiple: fileRequests.pickMultiple

    // The injected script's console messages ("isla:...") but the zoom
    // keys' (AppWebView handles those), the page title and each finished
    // load, for the app to read.
    signal pageMessage(string message)
    signal pageTitle(string title)
    signal pageLoaded
    // Quit took the page away; the app clears what it read off it.
    signal stopped
    // A notification was clicked; the app opens its view.
    signal openRequested
    // The view should close: a click outside the island, or a screen share
    // starting (see chooseDesktopMedia).
    signal closeRequested

    // Policy, overridden by an app that differs. Hosts whose permission
    // requests may be granted:
    function ownsHost(host) {
        return host === homeHost;
    }

    // Whether window.open of `url` gets a window in this profile rather
    // than going to the default browser.
    function keepsWindow(url) {
        return WebPage.hostOf(url) === homeHost;
    }

    // Whether a clicked link to `url` leaves for the default browser.
    function leavesOnClick(url) {
        return WebPage.hostOf(url) !== homeHost;
    }

    // Whether a main-frame navigation to `url` is dropped.
    function blocksNavigation(url) {
        return false;
    }

    // Whether a page notification skips the banner (history only).
    function isQuiet(notification) {
        return false;
    }

    function adjustUserAgent(agent) {
        return agent;
    }

    // Puts the page into `frame` (a WebFrame, which sets the zoom), creating
    // it on the first call. Nothing of Chromium runs before that: completing
    // a profile starts its processes, so even the profile is made here.
    function attach(frame) {
        // The picker needs the core; starting it with the page means it is
        // ready by the first attachment.
        Files.start();
        if (profile === null) {
            if (!keepsCookies)
                Quickshell.execDetached(["rm", "-f", "--", dataDir + "/Cookies", dataDir + "/Cookies-journal"]);
            profile = (prototype.createObject(root) as WebEngineProfilePrototype).instance();
            profile.httpUserAgent = adjustUserAgent(WebPage.chromeUserAgent(profile.httpUserAgent));
            WebPage.checkSpelling(profile);
            profile.presentNotification.connect(present);
            profile.downloadRequested.connect(download => download.accept());
            grantNotifications();
        }
        if (view === null)
            view = viewComponent.createObject(frame, {
                app: root
            });
        else if (view.parent !== frame)
            view.parent = frame;
        return view;
    }

    function reload() {
        failed = false;
        if (view !== null)
            view.reload();
    }

    function answerPick(paths) {
        fileRequests.answerPick(paths);
    }

    // The injected script with the saved state in front: the page's own
    // storage is not flushed reliably when the shell stops.
    function behaviorSource() {
        return behavior === "" ? "" : `${pageState}\n${behavior}`;
    }

    // The styles, the palette and Demo mode's class on <html>, which turns
    // the app's web/css/demo partials on.
    function styleSource() {
        return WebPage.styleScript("isla-css", stylesheet) + WebPage.styleScript("isla-colors", PagePalette.css) + WebPage.classScript("isla-demo", Demo.active);
    }

    // Injected into every load: the styles once as the document is created,
    // so the splash is black from the first frame, and again when it is
    // ready in case the page replaced <html>'s children meanwhile; the
    // behavior once it is ready (it waits for the app itself).
    function userScripts() {
        const styles = notifier.recorder + earlyScript + styleSource();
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
        view.runJavaScript(styleSource());
    }

    // The script disposes of its previous run, so a changed file applies
    // live.
    function rerunBehavior() {
        if (view === null)
            return;
        view.userScripts.collection = userScripts();
        if (!view.loading && behavior !== "")
            view.runJavaScript(behaviorSource());
    }

    // window.open from the page. The app's own windows (a call, a huddle)
    // must stay in this profile and keep their opener: the page renders into
    // them through that reference, so they get a window here (AppPopup).
    // Anything else is a link for the default browser.
    function openWindow(request) {
        const url = String(request.requestedUrl);
        if (!keepsWindow(url)) {
            AppLaunch.openLink(url);
            return;
        }
        const geometry = request.requestedGeometry;
        const popup = popupComponent.createObject(root, {
            app: root,
            implicitWidth: geometry.width > 0 ? geometry.width : popupSize.width,
            implicitHeight: geometry.height > 0 ? geometry.height : popupSize.height
        });
        request.openIn((popup as AppPopup).page);
    }

    // Main-frame navigation: link clicks off the app go to the browser.
    function navigate(request) {
        if (!request.isMainFrame)
            return;
        const url = String(request.url);
        if (blocksNavigation(url)) {
            request.reject();
            return;
        }
        if (request.navigationType === WebEngineNavigationRequest.LinkClickedNavigation && leavesOnClick(url)) {
            request.reject();
            AppLaunch.openLink(url);
        }
    }

    // The page's notifications become the island's (PageNotifier): a
    // banner with the sender's picture and a history entry, whose click
    // opens the app on the focused monitor and what it came from.
    function present(notification) {
        notifier.present(notification, isQuiet(notification));
    }

    // Granted to the app's own hosts only; the profile remembers the answer.
    // A camera granted is recorded so the in-use rows can name the app.
    function answerPermission(permission) {
        if (!permissions.includes(permission.permissionType) || !ownsHost(WebPage.hostOf(permission.origin))) {
            permission.deny();
            return;
        }
        permission.grant();
        const type = permission.permissionType;
        if (type === WebEnginePermission.PermissionType.MediaVideoCapture || type === WebEnginePermission.PermissionType.MediaAudioVideoCapture)
            WebCamera.grant(appName);
    }

    // getDisplayMedia, a screen share. On Wayland Chromium captures through
    // the xdg-desktop-portal ScreenCast and PipeWire: the request lists one
    // placeholder screen and no real windows, and the portal's own picker
    // (hyprland-share-picker: a screen, a window or a region) chooses once
    // capture starts, after the DesktopVideoCapture grant. The island's view
    // sits on the overlay layer above that picker and holds the keyboard, so
    // it closes first; the page keeps running and so does the share. No
    // system audio: QtWebEngine captures desktop audio on Windows only.
    function chooseDesktopMedia(request) {
        const screens = request.screensModel;
        if (screens.rowCount() === 0) {
            request.cancel();
            return;
        }
        closeRequested();
        request.selectScreen(screens.index(0, 0));
    }

    // Sites ask for notifications from banners and dialogs of their own
    // (which the injected styles hide) and drop every message banner while
    // Notification.permission is not "granted". So the app's origin is
    // granted up front, before the page loads.
    function grantNotifications() {
        const permission = profile.queryPermission(home, WebEnginePermission.PermissionType.Notifications);
        if (permission.state !== WebEnginePermission.State.Granted)
            permission.grant();
    }

    // Quit: the page goes away with its renderer (most of the app's memory).
    // The profile stays, so the next open is signed in.
    onRunningChanged: {
        if (!running && view !== null) {
            answerPick(null);
            view.destroy();
            view = null;
            failed = false;
            stopped();
        }
    }

    onStylesheetChanged: restyle()
    onBehaviorChanged: rerunBehavior()
    // The running page already knows its state; the next load must too.
    onPageStateChanged: if (view !== null)
        view.userScripts.collection = userScripts()

    Connections {
        target: PagePalette

        function onCssChanged() {
            root.restyle();
        }
    }

    Connections {
        target: Demo

        function onActiveChanged() {
            root.restyle();
        }
    }

    WebSources {
        id: sources

        dir: "apps/" + root.appId + "/web"
        styles: root.styles
        scripts: root.scripts
    }

    FileRequests {
        id: fileRequests

        returnTo: root.appId
        screen: root.screen
        parentWindow: root.view ? root.view.Window.window : null
    }

    Component {
        id: prototype

        WebEngineProfilePrototype {
            storageName: root.appId
            persistentStoragePath: root.dataDir
            cachePath: root.cacheDir
            httpCacheType: WebEngineProfile.DiskHttpCache
            persistentCookiesPolicy: root.keepsCookies ? WebEngineProfile.ForcePersistentCookies : WebEngineProfile.NoPersistentCookies
            persistentPermissionsPolicy: WebEngineProfile.StoreOnDisk
        }
    }

    Component {
        id: viewComponent

        AppWebView {}
    }

    Component {
        id: popupComponent

        AppPopup {}
    }

    PageNotifier {
        id: notifier

        appId: root.appId
        appName: root.appName
        cacheDir: root.cacheDir
        view: root.view
        onActivated: root.openRequested()
    }

    PageReplies {
        appId: root.appId
        view: root.view
    }
}
