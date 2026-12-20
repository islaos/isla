// A settings chip: glyph (or its place number) and a name on a 28 px fill pill, lit with the accent tint when on.
import QtQuick
import qs.services.state
import qs.ui

// Storybook Chip (settings and kit): 28 tall, padding 0 10,
// radius 14, 12 px, 5 between glyph and text. `place` > 0 swaps the
// glyph for a 16 px accent disc with the number (its place in an ordered
// choice). `interactive` makes it a focusable button (Space or Enter).
Rectangle {
    id: chip

    property string glyph
    property string text
    property int place: 0
    property bool on: false
    property bool dim: false
    property bool interactive: false

    signal clicked

    implicitWidth: content.implicitWidth + 20
    implicitHeight: 28
    radius: 14
    color: on ? Theme.accentTint : mouse.containsMouse ? Theme.fillHover : Theme.chip
    activeFocusOnTab: interactive

    Accessible.role: interactive ? Accessible.CheckBox : Accessible.StaticText
    Accessible.name: text + (place > 0 ? ", " + place : "")
    Accessible.checkable: interactive
    Accessible.checked: on
    Accessible.onPressAction: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    // The light theme's hairline (clear in dark).
    Rectangle {
        anchors.fill: parent
        radius: chip.radius
        color: "transparent"
        border.width: 1
        border.color: Theme.chipEdge
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 17
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        visible: chip.activeFocus
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 5

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.place > 0
            width: 16
            height: 16
            radius: 8
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: chip.place
                font.family: Theme.font
                font.pixelSize: Theme.fs(10)
                font.weight: Font.Bold
                color: Theme.inkOnAccent
                renderType: Theme.textRendering
            }
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.place === 0 && chip.glyph !== ""
            size: 13
            text: chip.glyph
            color: label.color
        }
        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            text: chip.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: chip.dim && !chip.on ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: chip.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
