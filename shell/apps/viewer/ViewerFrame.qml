// Isla Viewer's frame inside the island: the head, the media well with the transport or the folder strip under it and Info beside it, the tooltips, the keyboard help and the keys.
import QtQuick
import qs.apps.viewer.help
import qs.apps.viewer.info
import qs.apps.viewer.parts
import qs.apps.viewer.frame
import qs.apps.viewer.transport
import qs.apps.viewer.well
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
    readonly property bool stripBelow: stripDocked || springs.stripMoving
    readonly property bool stripWanted: stripIntent.wanted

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

    StripIntent {
        id: stripIntent

        hover: well.footHovered || stripLayer.hovered
    }

    FrameSprings {
        id: springs

        infoOpen: root.infoOpen
        stripDocked: root.stripDocked
        window: root.Window.window
    }

    FrameHead {
        app: root.app
        frame: root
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

        readonly property real column: width - springs.info
        readonly property real below: (Viewer.video ? 64 : 0) + springs.strip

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
        StripLayer {
            id: stripLayer

            frame: root
            body: body
            well: well
            spring: springs.strip
            width: body.width
            height: body.height
        }
        InfoPanel {
            x: body.width - 320
            width: 320
            height: body.height
            visible: springs.info > 1
            opacity: Math.min(1, springs.info / 332)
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
