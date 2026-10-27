// Isla Viewer's frame inside the island: the head, the media well with the transport or the folder strip under it and Info beside it, the tooltips, the keyboard help and the keys.
import QtQuick
import QtQuick.Effects
import qs.apps.viewer.head
import qs.apps.viewer.help
import qs.apps.viewer.info
import qs.apps.viewer.parts
import qs.apps.viewer.strip
import qs.apps.viewer.transport
import qs.apps.viewer.well
import qs.services.state
import qs.ui

// Index.html's sizes: padding 16 top, 12 sides and bottom; the head 40;
// the well 12 under it to 12 from the bottom. A video's transport (52)
// sits 12 under the well; Info (320) 12 beside the well, full height.
// The strip (80) docks 12 under that while pinned (S), shrinking the
// well; while the pointer rests on the well's foot it floats on the
// well instead, 12 in from its sides and bottom with the island's
// shadow, and nothing changes size (the video's player restarts on a
// resize). The docked strip and Info open on springs stepped on this
// window's frames; the well and the port refit in C++ as they do. The
// head and the body reveal as the island grows into the viewer.
FocusScope {
    id: root

    required property var app
    property bool infoOpen: false
    property bool stripPinned: false
    property bool helpOpen: false
    readonly property alias tips: tipLayer
    readonly property alias playback: playbackState
    readonly property var port: well.port
    readonly property var picture: well.picture
    readonly property var video: well.video
    readonly property var transport: transportRow
    // Edit asks once the picture showed, or the player refused it (its
    // toast then gives the well's reason); not while it loads.
    readonly property bool canEdit: picture !== null && (picture.status === "ready" || picture.status === "error")
    readonly property bool stripDocked: Viewer.entries.length > 1 && stripPinned
    readonly property bool stripFloating: Viewer.entries.length > 1 && stripWanted && !stripPinned
    // Docked, or still springing out of it: placed under the well.
    readonly property bool stripBelow: stripDocked || stripSpring.moving
    property bool stripWanted: false

    function shownChanged(shown) {
        if (shown)
            forceActiveFocus();
    }

    focus: true
    Keys.onPressed: event => event.accepted = keyMap.handle(event)

    Binding {
        target: Viewer
        property: "frame"
        value: root
    }

    ViewerKeys {
        id: keyMap

        frame: root
    }
    Playback {
        id: playbackState
    }

    // The pointer rests on the well's foot 400 ms before the strip opens,
    // and leaves it and the strip 400 ms before it closes.
    readonly property bool stripHover: well.footHovered || strip.hovered
    onStripHoverChanged: stripRest.restart()
    Timer {
        id: stripRest

        interval: 400
        onTriggered: root.stripWanted = root.stripHover
    }

    Spring {
        id: infoSpring

        target: root.infoOpen ? 332 : 0
        response: 0.42
        dampingFraction: 0.9
        epsilon: 0.5
        window: root.Window.window
    }
    Spring {
        id: stripSpring

        target: root.stripDocked ? 92 : 0
        response: 0.42
        dampingFraction: 0.9
        epsilon: 0.5
        window: root.Window.window
    }

    Reveal {
        id: headReveal

        x: 12
        y: 16
        width: parent.width - 24
        height: 40
        shown: root.app.shown
        delay: 60
        fromScale: 0.98
        transformOrigin: Item.Top

        ViewerHead {
            anchors.fill: parent
            frame: root
        }
    }

    Reveal {
        id: body

        x: 12
        y: 68
        width: parent.width - 24
        height: parent.height - 68 - 12
        shown: root.app.shown
        delay: 90
        inDuration: 340
        fromScale: 0.98

        readonly property real column: width - infoSpring.value
        readonly property real below: (Viewer.video ? 64 : 0) + stripSpring.value

        MediaWell {
            id: well

            width: body.column
            height: body.height - body.below
            frame: root
        }
        Transport {
            id: transportRow

            y: well.height + 12
            width: body.column
            visible: Viewer.video
            video: root.video
            playback: root.playback
            tips: root.tips
        }
        // The floating strip's fade; the docked one fades on its spring.
        Item {
            width: body.width
            height: body.height
            opacity: root.stripDocked || root.stripFloating ? 1 : 0
            // Not `opacity > 0`: that binding would run on every frame.
            visible: root.stripBelow || root.stripFloating || stripFade.running

            Behavior on opacity {
                NumberAnimation {
                    id: stripFade

                    duration: Theme.reducedMotion ? 0 : 180
                    easing.type: Easing.OutCubic
                }
            }

            RectangularShadow {
                x: strip.x
                y: strip.y
                width: strip.width
                height: strip.height
                visible: !root.stripBelow
                radius: 22
                blur: 24
                offset.y: 8
                color: Theme.shadow
            }
            FolderStrip {
                id: strip

                x: root.stripBelow ? 0 : 12
                y: root.stripBelow ? body.height - 80 : well.height - 92
                width: body.column - (root.stripBelow ? 0 : 24)
                height: 80
                ground: root.stripBelow ? Theme.raised : Theme.overlay
                visible: !root.stripBelow || stripSpring.value > 1
                opacity: root.stripBelow ? Math.min(1, stripSpring.value / 92) : 1
            }
        }
        InfoPanel {
            x: body.width - 320
            width: 320
            height: body.height
            visible: infoSpring.value > 1
            opacity: Math.min(1, infoSpring.value / 332)
            frame: root
        }
    }

    KeysHelp {
        anchors.centerIn: body
        visible: root.helpOpen
        video: Viewer.video
    }

    TipLayer {
        id: tipLayer
    }
}
