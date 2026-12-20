// Round glyph button for the Desk's toolbars, with toggle, badge and drop-hover states.
import QtQuick
import qs.services.state
import qs.ui

// A round glyph button for the Desk's toolbars. `on` marks a toggled state
// (filled), `badge` shows a count in the corner (the shelf), and `dropHot`
// lights it while a drag hovers it.
Item {
    id: button

    // Its own flag, not `enabled`: a parent turned off (the view closing)
    // must not dim it, only the button's own state.
    property bool available: true
    property string glyph
    property string label
    property bool on: false
    property int badge: 0
    property bool dropHot: false
    property real diameter: 34
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: diameter
    implicitHeight: diameter
    enabled: available
    opacity: available ? 1 : 0.35

    Accessible.role: Accessible.Button
    Accessible.name: label

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: button.dropHot ? Theme.accent : (button.on ? Theme.fillHover : (button.hovered ? Theme.fill : "transparent"))
        scale: mouse.pressed ? 0.94 : 1

        Glyph {
            anchors.centerIn: parent
            text: button.glyph
            size: Math.round(button.diameter * 0.52)
            color: button.dropHot ? Theme.inkOnAccent : Theme.ink
        }

        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        visible: button.badge > 0
        x: parent.width - width + 3
        y: -2
        width: Math.max(height, badgeText.implicitWidth + 8)
        height: 16
        radius: 8
        color: Theme.accent

        Text {
            id: badgeText

            anchors.centerIn: parent
            text: button.badge > 99 ? "99+" : button.badge
            font.family: Theme.font
            font.pixelSize: Theme.fs(10)
            font.weight: Font.Bold
            color: Theme.inkOnAccent
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
