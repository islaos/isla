// The frame a web app's page sits in on one monitor: reveals with the view, sets the page zoom, covers a failed load, draws the page's menu.
import QtQuick
import qs.apps.web.menu
import qs.services.core
import qs.services.state
import qs.ui

// One monitor's place for the app's shared page (WebApp.attach moves the
// page here). Hidden, it is invisible and disabled, so the page keeps
// running (and notifying) without drawing or taking input. The page's
// right-click menu sits over it here, not inside the page: the menu takes
// the keyboard, and the page's own focus must survive that.
Reveal {
    id: frame

    required property WebApp app
    // The page's zoom here (AppWebView reads it).
    property real webZoom: 1
    // The same zoom in the frame's pixels, which the island scales by the
    // interface size while the page does not: the card and the menu that
    // stand in for the page draw at it, the size of the page's own.
    readonly property real pageZoom: webZoom / Theme.ui

    // The page's context menu request (AppWebView), in the page's pixels.
    function showMenu(request) {
        pageMenu.popup(request);
    }

    delay: 60
    inDuration: 340
    fromScale: 0.97
    transformOrigin: Item.Top

    LoadFailedCard {
        anchors.fill: parent
        visible: frame.app.failed
        z: 1
        appName: frame.app.appName
        zoom: frame.pageZoom
        onRetry: frame.app.reload()
    }

    PageMenu {
        id: pageMenu

        anchors.fill: parent
        z: 2
        view: frame.app.view
        zoom: frame.pageZoom
        onOpenExternally: url => AppLaunch.openLink(url)
    }
}
