// The card both the lock and the greeter hang from the top edge: the island's body growing out of the resting pill on the island's springs, and its clipped content area.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.ui

// HANDOFF "Slice 14": width 460, radius 40, grown with the island's growing
// springs (width 0.44 / 0.74, height 0.5 / 0.72, radius 0.42 / 0.9,
// PillMotion) and shrunk back with the shrinking pair (0.38 / 0.86, 0.4 /
// 0.88), so it lands where the island rests. `open` false is the resting
// pill (200 x 32, radius 16). Children go in the clipped area, which is as
// wide and tall as the body. `floating` draws it instead as a free card
// (a rounded sheet with a shadow, fading in as it grows from the pill), for a
// surface that has no island to hang from: the greeter.
Item {
    id: chrome

    property bool open: false
    // The body's height when open, from its content.
    property real fullHeight: 0
    property bool floating: false
    default property alias content: area.data
    readonly property real bodyWidth: widthSpring.value

    width: floating ? widthSpring.value : shape.width
    height: floating ? heightSpring.value : shape.height

    Spring {
        id: widthSpring

        target: chrome.open ? 460 : 200
        window: chrome.Window.window
        response: chrome.open ? 0.44 : 0.38
        dampingFraction: chrome.open ? 0.74 : 0.86
    }
    Spring {
        id: heightSpring

        target: chrome.open ? chrome.fullHeight : 32
        window: chrome.Window.window
        response: chrome.open ? 0.5 : 0.4
        dampingFraction: chrome.open ? 0.72 : 0.88
    }
    Spring {
        id: radiusSpring

        target: chrome.open ? 40 : 16
        window: chrome.Window.window
        response: 0.42
        dampingFraction: 0.9
    }

    IslaShape {
        id: shape

        visible: !chrome.floating
        bodyWidth: widthSpring.value
        bodyHeight: heightSpring.value
        radius: radiusSpring.value
        openness: 1
    }

    RectangularShadow {
        anchors.fill: sheet
        visible: chrome.floating
        radius: sheet.radius
        blur: 64
        offset.y: 24
        color: Theme.shadow
        opacity: sheet.opacity
    }

    Rectangle {
        id: sheet

        anchors.fill: parent
        visible: chrome.floating
        radius: radiusSpring.value
        color: Theme.sheet
        opacity: chrome.open ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
    }

    Item {
        id: area

        x: chrome.floating ? 0 : shape.shoulder
        width: shape.bodyWidth
        height: shape.bodyHeight
        clip: true
    }
}
