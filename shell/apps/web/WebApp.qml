pragma ComponentBehavior: Bound

// Base of the island's web app services: one shared page, its profile, injected style and script, and link policy.
import QtQuick
import QtWebEngine
import Quickshell
import qs.apps.web.notify
import qs.apps.web.page
import qs.services.core
import qs.services.state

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
//
// A Scope, not a Singleton: a plugin's pages (plugin/PluginWebApp) are
// built on it too, and there may be several.
Scope {
    id: root

    // Who the app is: its storage, web/ folder and desktop entry
    // (isla-<appId>), and the name its notifications carry.
    property string appId
    property string appName
    property url home
    // Opened before and not quit (IslaState); the monitor it is open on.
    property bool running
    property string screen
    // In the island's look, or (false) as the site draws itself: then only
    // Demo mode's blur is injected, and the script keeps to what the island
    // needs (window.__islaOriginal tells it). Each app picks its partials.
    property bool restyled: IslaState.appsRestyle[appId] !== false
    // JS run before the behavior on every load: the saved state it reads.
    property string pageState
    // JS run from the first frame on, before the styles.
    property string earlyScript
    // The partials under web/, in order (WebSources).
    property list<string> styles
    property list<string> scripts
    // What the page may use, for its own hosts (ownsHost).
    property list<int> permissions
    // Its notifications become the island's; off, the page may not send any.
    property bool notifies: true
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
    readonly property alias injection: injection
    readonly property alias router: router
    readonly property alias files: fileRequests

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

    // The zoom keys: "in", "out" or "reset".
    function zoomBy(step) {
        IslaState.zoomApp(appId, step);
    }

    // Puts the page into `frame` (a WebFrame, which sets the zoom), creating
    // it on the first call (PageHost).
    function attach(frame) {
        return host.attach(frame);
    }

    function reload() {
        failed = false;
        view?.reload();
    }

    // The page's notifications become the island's (PageNotifier): a
    // banner with the sender's picture and a history entry, whose click
    // opens the app on the focused monitor and what it came from.
    function present(notification) {
        notifier.present(notification, isQuiet(notification));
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

    PageHost {
        id: host

        app: root
    }

    PageScripts {
        id: injection

        app: root
        recorder: notifier.recorder
    }

    PageRouter {
        id: router

        app: root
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
