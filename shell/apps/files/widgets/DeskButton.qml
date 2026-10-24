// Rounded text button for the Desk's sheets and panels (primary, danger, quiet).
import QtQuick
import qs.services.state
import qs.ui

// A rounded text button for sheets and panels: `primary` fills it with the
// accent (with `danger`, the danger color), `danger` alone tints the label,
// `quiet` drops the fill until hovered.
Rectangle {
    id: button

    // Its own flag, not `enabled`: a parent turned off (the view closing)
    // must not dim it, only the button's own state.
    property bool available: true
    property string text
    property string glyph
    property bool primary: false
    property bool danger: false
    property bool quiet: false
    property int fontSize: 13
    readonly property bool hovered: mouse.containsMouse
    readonly property color solid: danger ? Theme.danger : Theme.accent
    readonly property color inkOnSolid: danger ? Theme.inkOnDanger : Theme.inkOnAccent

    signal clicked

    implicitWidth: row.implicitWidth + 28
    implicitHeight: 34
    radius: height / 2
    enabled: available
    opacity: available ? 1 : 0.4
    color: primary ? (hovered ? Theme.mix(solid, inkOnSolid, 0.12) : solid) : (hovered ? Theme.fillHover : (quiet ? "transparent" : Theme.fill))
    scale: mouse.pressed ? 0.97 : 1
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Theme.ink

    Accessible.role: Accessible.Button
    Accessible.name: text

    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            text: button.glyph
            size: button.fontSize + 3
            color: label.color
        }
        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(button.fontSize)
            font.weight: button.primary ? Font.Bold : Font.Medium
            color: button.primary ? button.inkOnSolid : (button.danger ? Theme.danger : Theme.ink)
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

    Behavior on scale {
        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }
}
