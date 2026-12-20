pragma ComponentBehavior: Bound

// What a web app's page asks of the island: new windows, navigation, permissions and screen sharing.
import QtQuick
import QtWebEngine
import qs.apps.web
import qs.services.core
import qs.services.privacy.grants

// `app` is the WebApp whose policy functions (keepsWindow, blocksNavigation,
// ownsHost ...) decide each request.
QtObject {
    id: root

    required property var app

    // window.open from the page. The app's own windows (a call, a huddle)
    // must stay in this profile and keep their opener: the page renders into
    // them through that reference, so they get a window here (AppPopup).
    // Anything else is a link for the default browser.
    function openWindow(request) {
        const url = String(request.requestedUrl);
        if (!app.keepsWindow(url)) {
            AppLaunch.openLink(url);
            return;
        }
        const geometry = request.requestedGeometry;
        const popup = popupComponent.createObject(app, {
            app: app,
            implicitWidth: geometry.width > 0 ? geometry.width : app.popupSize.width,
            implicitHeight: geometry.height > 0 ? geometry.height : app.popupSize.height
        });
        request.openIn((popup as AppPopup).page);
    }

    // Main-frame navigation: link clicks off the app go to the browser.
    function navigate(request) {
        if (!request.isMainFrame)
            return;
        const url = String(request.url);
        if (app.blocksNavigation(url)) {
            request.reject();
            return;
        }
        if (request.navigationType === WebEngineNavigationRequest.LinkClickedNavigation && app.leavesOnClick(url)) {
            request.reject();
            AppLaunch.openLink(url);
        }
    }

    // Granted to the app's own hosts only; the profile remembers the answer.
    // A camera granted is recorded so the in-use rows can name the app.
    function answerPermission(permission) {
        if (!app.permissions.includes(permission.permissionType) || !app.ownsHost(WebPage.hostOf(permission.origin))) {
            permission.deny();
            return;
        }
        permission.grant();
        const type = permission.permissionType;
        if (type === WebEnginePermission.PermissionType.MediaVideoCapture || type === WebEnginePermission.PermissionType.MediaAudioVideoCapture)
            WebCamera.grant(app.appName);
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
        app.closeRequested();
        request.selectScreen(screens.index(0, 0));
    }

    property Component popupComponent: Component {
        AppPopup {}
    }
}
