// A window a web app's page opened for itself (a call, a huddle), floating in the app's profile.
import QtQuick
import QtWebEngine
import Quickshell

// A window the page opened with window.open, as a normal floating window
// (Hyprland centers it by its title, see modules/hyprland.conf). It stays
// in the app's profile and keeps its opener, which renders into it. Gone
// when the page closes it or the user does.
FloatingWindow {
    id: popup

    required property WebApp app
    property alias page: popupView

    title: app.popupTitle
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
        profile: popup.app.profile
        settings.screenCaptureEnabled: popup.app.capturesScreen

        onPermissionRequested: permission => popup.app.answerPermission(permission)
        onDesktopMediaRequested: request => popup.app.chooseDesktopMedia(request)
        onNewWindowRequested: request => popup.app.openWindow(request)
        onNavigationRequested: request => {
            if (popup.app.popupGuardsLinks)
                popup.app.navigate(request);
        }
        onFullScreenRequested: request => request.accept()
        onJavaScriptConsoleMessage: (level, message, line, source) => {}
        onWindowCloseRequested: popup.visible = false
    }
}
