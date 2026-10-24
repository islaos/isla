// Rounded pill button for the picker, Quick Look, print and scan sheets.
import QtQuick
import qs.services.state
import qs.ui

// A rounded pill button for the picker, Quick Look, print and scan sheets:
// `accent` is the sheet's main action, the plain one sits on the neutral
// fill, `quiet` only lights up on hover.
Rectangle {
    id: button

    // Its own flag, not `enabled`: a parent turned off (the view closing)
    // must not dim it, only the button's own state.
    property bool available: true
    property string text
    property string glyph
    property bool accent: false
    property bool quiet: false
    // The pill's height; text and glyph follow it.
    property real size: 34
    readonly property bool hovered: mouse.containsMouse
    readonly property color ink: accent ? Theme.inkOnAccent : Theme.ink

    signal clicked

    implicitWidth: row.implicitWidth + Math.round(size * (text === "" ? 0.5 : 0.9))
    implicitHeight: size
    radius: height / 2
    color: accent ? (hovered ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.12) : Theme.accent) : (hovered ? Theme.fillHover : (quiet ? "transparent" : Theme.fill))
    enabled: available
    opacity: available ? 1 : 0.4
    scale: mouse.pressed ? 0.96 : 1
    Accessible.role: Accessible.Button
    Accessible.name: text

    Row {
        id: row

        anchors.centerIn: parent
        spacing: Math.round(button.size * 0.2)

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            text: button.glyph
            size: Math.round(button.size * 0.5)
            color: button.ink
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.text !== ""
            text: button.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(Math.round(button.size * 0.41))
            font.weight: Font.Bold
            color: button.ink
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
            duration: 140
            easing.type: Easing.OutCubic
        }
    }
}
