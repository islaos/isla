// A share picker footer button: a 34 px capsule on the fill, or solid accent with a glyph.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: button

    property string text: ""
    property string glyph: ""
    property bool primary: false

    signal clicked

    implicitWidth: content.width + 36
    implicitHeight: 34
    radius: 17
    color: primary ? Theme.accent : hover.hovered ? Theme.fillHover : Theme.fill
    opacity: tap.pressed ? 0.85 : 1

    Behavior on color {
        ColorAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    // Brightens the accent on hover, as the mock's brightness(1.1).
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "#ffffff"
        opacity: button.primary && hover.hovered ? 0.1 : 0
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.inkOnAccent
            text: button.glyph
            visible: button.glyph !== ""
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.font
            // 13.5 px (points at 96 dpi; pixelSize takes whole pixels).
            font.pointSize: Theme.pt(13.5)
            font.weight: Font.Bold
            color: button.primary ? Theme.inkOnAccent : Theme.ink
            renderType: Theme.textRendering
        }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap

        onTapped: button.clicked()
    }
}
