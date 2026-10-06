// One of a banner's pill buttons: a notification's action, or Reply, as bold text (and a glyph) on the fill.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: button

    property string text
    property string glyph: ""

    signal clicked

    height: 30
    radius: 15
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    scale: mouse.pressed ? 0.96 : 1

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutBack
        }
    }

    Row {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, button.width - 16)
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            size: 15
            text: button.glyph
            color: Theme.ink
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, button.width - 16 - (button.glyph !== "" ? 21 : 0))
            elide: Text.ElideRight
            text: button.text
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Text.NativeRendering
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
