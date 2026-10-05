// The frame a web app's page sits in on one monitor: reveals with the view, sets the page zoom, covers a failed load.
import QtQuick
import qs.ui

// One monitor's place for the app's shared page (WebApp.attach moves the
// page here). Hidden, it is invisible and disabled, so the page keeps
// running (and notifying) without drawing or taking input.
Reveal {
    id: frame

    required property WebApp app
    // The page's zoom here (AppWebView reads it).
    property real webZoom: 1

    delay: 60
    inDuration: 340
    fromScale: 0.97
    transformOrigin: Item.Top

    LoadFailedCard {
        anchors.fill: parent
        visible: frame.app.failed
        z: 1
        appName: frame.app.appName
        onRetry: frame.app.reload()
    }
}
