// A window a web app's page opened for itself (a call, a huddle), floating in the app's profile.
import QtQuick
import QtWebEngine
import Quickshell
import qs.services.state

// A window the page opened with window.open, as a normal floating window
// (Hyprland centers it by its title, see modules/hyprland.lua). It stays
// in the app's profile and keeps its opener, which renders into it. Gone
// when the page closes it or the user does.
//
// It wears the app's look: the app's stylesheet and the island palette
// (PageScripts.styleSource; Demo mode's blur alone when the site keeps its
// own look), with <html> marked isla-popup so the app's styles can tell its
// windows from its page (Slack's huddle window,
// apps/slack/web/css/calls/window.css). No zoom: CSS px are screen px.
FloatingWindow {
    id: popup

    required property WebApp app
    property alias page: popupView

    readonly property string marker: `(() => {
    const mark = () => document.documentElement.classList.add("isla-popup");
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

    function source() {
        return popup.app.stylesheet === "" ? "" : (popup.app.restyled ? marker : "") + popup.app.injection.styleSource();
    }

    // The styles from the first frame, and again once the document is
    // ready in case the page replaced <html>'s children meanwhile.
    function userScripts() {
        const scripts = [];
        if (source() === "")
            return scripts;
        for (const point of [WebEngineScript.DocumentCreation, WebEngineScript.DocumentReady]) {
            const script = WebEngine.script();
            script.name = point === WebEngineScript.DocumentCreation ? "isla-popup-early" : "isla-popup-ready";
            script.sourceCode = source();
            script.injectionPoint = point;
            script.worldId = WebEngineScript.MainWorld;
            script.runsOnSubFrames = false;
            scripts.push(script);
        }
        return scripts;
    }

    function restyle() {
        popupView.userScripts.collection = userScripts();
        if (source() !== "")
            popupView.runJavaScript(source());
    }

    title: app.popupTitle
    color: Theme.sheet
    visible: true
    onVisibleChanged: {
        if (!visible)
            popup.destroy();
    }

    Connections {
        target: popup.app

        function onStylesheetChanged() {
            popup.restyle();
        }
    }

    Connections {
        target: PagePalette

        function onCssChanged() {
            popup.restyle();
        }
    }

    WebEngineView {
        id: popupView

        anchors.fill: parent
        backgroundColor: popup.app.restyled ? Theme.sheet : "white"
        profile: popup.app.profile
        settings.screenCaptureEnabled: popup.app.capturesScreen

        onPermissionRequested: permission => popup.app.router.answerPermission(permission)
        onDesktopMediaRequested: request => popup.app.router.chooseDesktopMedia(request)
        onNewWindowRequested: request => popup.app.router.openWindow(request)
        onNavigationRequested: request => {
            if (popup.app.popupGuardsLinks)
                popup.app.router.navigate(request);
        }
        onFullScreenRequested: request => request.accept()
        onJavaScriptConsoleMessage: (level, message, line, source) => {}
        onWindowCloseRequested: popup.visible = false
        // A page the opener writes into never loads; one with a URL does,
        // and gets the styles again once it has.
        onLoadingChanged: request => {
            if (request.status === WebEngineView.LoadSucceededStatus)
                popup.restyle();
        }

        Component.onCompleted: userScripts.collection = popup.userScripts()
    }
}
