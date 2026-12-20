// The launch's shared element: the app's icon leaves its hub tile or launcher row, flies to the open app's header corner on a spring and flies back when the app closes.
import QtQuick
import Quickshell
import qs.services.island
import qs.services.state
import qs.ui

// Laid over the island's body, inside its clip. Flight (services/island)
// holds the app and the spot it left from; a launch that was never marked
// (a notification, a key, IPC) shows no flier. The icon is the white glyph
// while small and the app's tile as it lands, and it fades out over the
// last 40% of the flight (every app draws its own header). A close that
// ends at rest, not back on the hub, fades the icon in place at the header
// instead of flying into a closing island.
Item {
    id: flier

    // The island's shape: the flier covers its body.
    required property var shape
    property string screenName
    x: shape.shoulder
    width: shape.bodyWidth
    height: shape.bodyHeight
    // An app's own view (not the launcher or the panel) is on screen here.
    property bool opened: false
    // The hub is on screen: the icon's way back.
    property bool homeOpen: false
    // Where it lands: the header's icon spot.
    property real toX: 18
    property real toY: 12
    property real toSize: 28

    readonly property bool mine: Flight.app !== null && Flight.screen === screenName
    property bool engaged: false
    readonly property real p: spring.value
    // Takes off and lands at the header (no flight): marked "direct", or closing to rest.
    readonly property bool direct: Flight.from === "direct" || !opened && !homeOpen
    readonly property real fromX: direct ? toX - width / 2 : Flight.x
    readonly property real fromY: direct ? toY : Flight.y
    readonly property real fromSize: direct ? toSize : Flight.size
    readonly property real size: fromSize + (toSize - fromSize) * p
    readonly property real tile: Math.max(0, Math.min(1, p * 1.6 - 0.3))
    readonly property real fade: (direct ? Math.min(1, p) : 1) * (p > 0.6 ? Math.max(0, (1 - p) / 0.4) : 1)

    clip: true
    visible: p > 0.002

    onOpenedChanged: {
        if (opened && mine && Flight.armed) {
            engaged = true;
            Flight.armed = false;
        }
    }

    Spring {
        id: spring

        target: flier.engaged && flier.opened ? 1 : 0
        window: flier.Window.window
        response: 0.52
        dampingFraction: 0.82
        epsilon: 0.001
        onMovingChanged: if (!moving && flier.engaged && !flier.opened) {
            flier.engaged = false;
            Flight.clear();
        }
    }

    Item {
        x: flier.width / 2 + flier.fromX + (flier.toX - flier.width / 2 - flier.fromX) * flier.p
        y: flier.fromY + (flier.toY - flier.fromY) * flier.p
        width: flier.size
        height: flier.size
        opacity: flier.fade

        AppMark {
            anchors.fill: parent
            app: Flight.app
            tile: flier.tile
        }
    }
}
