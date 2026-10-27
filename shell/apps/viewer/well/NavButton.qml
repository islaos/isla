// Isla Viewer's previous or next button on the well's side: 40 round on the overlay with the island's shadow, glyph 22, greyed at the folder's end, its key in the tooltip.
import QtQuick
import QtQuick.Effects
import qs.panel.hub
import qs.services.state
import qs.ui
import qs.ui.motion

// The mock's `.nav`: `overlay`, hovered `knob` (an opaque mix, so the
// fade between the two is a HoverFill of the knob over the overlay).
// Shown by the well while the pointer is over it (`shown`); the keys
// work either way. Off `available` (the first or the last file) it fades
// to 0.4 and takes no pointer.
Item {
    id: nav

    property string glyph
    property bool shown: false
    property bool available: true
    property string tipTitle
    property string tipKey
    property var tips: null
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    width: 40
    height: 40
    opacity: shown ? (available ? 1 : 0.4) : 0
    // Not `opacity > 0`: that binding would run on every frame of the fade.
    visible: shown || fade.running

    Accessible.role: Accessible.Button
    Accessible.name: tipTitle
    Accessible.onPressAction: nav.clicked()
    onHoveredChanged: tips?.track(nav, hovered)

    Behavior on opacity {
        NumberAnimation {
            id: fade

            duration: Theme.reducedMotion ? 0 : 160
            easing.type: Easing.OutCubic
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: 20
        blur: 24
        offset.y: 8
        color: Theme.shadow
    }
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.overlay

        HoverFill {
            radius: 20
            color: Theme.fillHover
            under: Theme.overlay
            on: nav.hovered && !mouse.pressed
        }
        HoverFill {
            radius: 20
            color: Theme.fillPress
            on: mouse.pressed
            instant: true
        }
        Glyph {
            anchors.centerIn: parent
            size: 22
            text: nav.glyph
        }
    }
    HubRing {
        shown: nav.activeFocus
        cornerRadius: 20
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: nav.available && nav.shown
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: nav.clicked()
    }
}
