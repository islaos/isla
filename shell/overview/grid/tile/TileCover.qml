// The placeholder over a window tile: the raised surface and the app icon, fading out once the snapshot has landed.
import QtQuick
import Quickshell.Widgets
import qs.services.state
import qs.ui.wave

// Until a snapshot lands: the raised surface and the app icon, then a
// 140 ms crossfade to the snapshot by fading this cover out (the
// snapshot itself stays fully drawn: a layer under opacity 0 is never
// processed, so it could not grab), on the overlay's frames alone.
// Opacity only; reduced motion cuts.
Rectangle {
    id: cover

    // Whether the tile's snapshot has landed, the app icon and the tile's size.
    property bool snapped: false
    property string icon: ""
    readonly property real side: Math.min(width, height)

    // Back to the placeholder at once, with no fade.
    function jump() {
        coverFade.jump();
    }

    color: Theme.raised
    visible: opacity > 0.001

    WaveTween {
        id: coverFade

        target: cover
        prop: "opacity"
        to: cover.snapped ? 0 : 1
        duration: Theme.reducedMotion ? 0 : 140
        easing: Easing.OutCubic
    }

    IconImage {
        anchors.centerIn: parent
        implicitSize: Math.max(12, Math.min(32, Math.floor(cover.side * 0.5)))
        backer.sourceSize.width: actualSize * Theme.ui
        backer.sourceSize.height: actualSize * Theme.ui
        source: cover.icon
        visible: cover.icon !== ""
        asynchronous: true
    }
}
