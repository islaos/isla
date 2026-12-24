// A web app's page: the WebEngineView its WebApp creates once, wired to it, with the mouse's side buttons.
import QtQuick
import QtWebEngine
import qs.services.state

// The one page of a web app (WebApp.attach creates it), moved between the
// monitors' frames (WebFrame), which set its zoom. Everything the page asks
// for goes to its app: permissions, file dialogs, new windows, navigation,
// the injected script's console messages and the title. The shared zoom
// keys' messages (/apps/web/js/zoom.js) step the app's saved zoom instead.
WebEngineView {
    id: page

    required property WebApp app

    // The island draws its views scaled by the interface size (Theme.ui);
    // a page under that transform would blur, so it undoes it and fills
    // its frame in the screen's own pixels. Its zoom stays the app's.
    width: parent ? parent.width * Theme.ui : 0
    height: parent ? parent.height * Theme.ui : 0
    scale: 1 / Theme.ui
    transformOrigin: Item.TopLeft
    zoomFactor: {
        const frame = parent as WebFrame;
        return frame && frame.webZoom ? frame.webZoom : 1;
    }
    // No white flash before the injected styles land. A site in its own
    // look expects a browser's white behind it once it has loaded.
    property bool painted: false
    backgroundColor: app.restyled || !painted ? Theme.sheet : "white"
    profile: app.profile
    settings.screenCaptureEnabled: app.capturesScreen

    onPermissionRequested: permission => app.router.answerPermission(permission)
    onFileDialogRequested: request => app.files.open(request)
    // target=_blank links and window.open.
    onNewWindowRequested: request => app.router.openWindow(request)
    // Links that would navigate the pill away from the app.
    onNavigationRequested: request => app.router.navigate(request)
    onFullScreenRequested: request => request.reject()
    onDesktopMediaRequested: request => app.router.chooseDesktopMedia(request)
    // The engine's own menu (Save page, View page source) never shows: the
    // frame draws the island's (PageMenu). Right clicks the site handles
    // itself never get here.
    onContextMenuRequested: request => {
        request.accepted = true;
        (parent as WebFrame)?.showMenu(request);
    }
    // The site's own console chatter stays out of the shell's log; with a
    // handler connected the engine no longer prints it.
    onJavaScriptConsoleMessage: (level, message, line, source) => {
        const step = /^isla:zoom:(in|out|reset)$/.exec(message);
        if (step)
            IslaState.zoomApp(app.appId, step[1]);
        else
            app.pageMessage(message);
    }
    onTitleChanged: app.pageTitle(title)
    // Aborted loads (-3, a newer navigation took over) are not failures.
    onLoadingChanged: request => {
        if (request.status === WebEngineView.LoadFailedStatus && request.errorCode !== -3)
            app.failed = true;
        else if (request.status === WebEngineView.LoadSucceededStatus) {
            app.failed = false;
            painted = true;
            app.pageLoaded();
        }
    }

    Component.onCompleted: {
        userScripts.collection = app.injection.start();
        url = app.startUrl || app.home;
        app.startUrl = "";
    }

    // The mouse's side buttons call the injected script's back() and
    // forward(). The engine never hands them to the page, so a layer over
    // it takes them, and only them: every other button reaches the page.
    Item {
        anchors.fill: parent
        z: 1

        TapHandler {
            acceptedButtons: Qt.BackButton | Qt.ForwardButton
            onTapped: (eventPoint, button) => page.runJavaScript(button === Qt.BackButton ? "window.__isla?.back()" : "window.__isla?.forward()")
        }
    }
}
