// Isla Viewer's labelled button (Undo, Show in Isla Files, Copy path): 32 tall, radius 16, a fill with the glyph 16 and the words 12 bold, its key dim after them.
import QtQuick
import qs.panel.hub
import qs.services.state
import qs.ui
import qs.ui.motion

// The mock's `.btn`: `fill`, padding 0 12, gap 8; `fillHover` fades in on
// hover and `fillPress` when pressed (HoverFills over the fill). `hint`
// (Ctrl+Z) is 11 in `inkDim`.
Rectangle {
    id: button

    property string glyph
    property string text
    property string hint

    signal clicked

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 32
    radius: 16
    color: Theme.fill
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()

    HoverFill {
        radius: 16
        color: Theme.fillHover
        under: Theme.fill
        on: mouse.containsMouse && !mouse.pressed
    }
    HoverFill {
        radius: 16
        color: Theme.fillPress
        under: Theme.fill
        on: mouse.pressed
        instant: true
    }
    HubRing {
        shown: button.activeFocus
        cornerRadius: 16
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            size: 16
            text: button.glyph
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.hint !== ""
            text: button.hint
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkDim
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
