// One of a banner's pill buttons: a notification's action, or Reply, as bold text (and a glyph) on the fill.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: button

    property string text
    property string glyph: ""
    // Size multiplier (Theme.notice on the banner): 30 tall at 1, the
    // glyph 15 and the label 13 bold, 6 apart, 8 in from each end.
    property real k: 1
    readonly property int inset: Math.round(16 * k)
    readonly property int glyphSize: Math.round(15 * k)

    signal clicked

    height: Math.round(30 * k)
    radius: height / 2
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill
    scale: pressSpring.value

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }
    // The press: the mock's spring (0.2 / 0.62), so release overshoots a hair.
    Spring {
        id: pressSpring

        target: mouse.pressed && !Theme.reducedMotion ? 0.96 : 1
        response: 0.2
        dampingFraction: 0.62
        epsilon: 0.0005
        value: 1
    }

    Row {
        anchors.centerIn: parent
        width: Math.min(implicitWidth, button.width - button.inset)
        spacing: Math.round(6 * button.k)

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            size: button.glyphSize
            text: button.glyph
            color: Theme.ink
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, button.width - button.inset - (button.glyph !== "" ? button.glyphSize + parent.spacing : 0))
            elide: Text.ElideRight
            text: button.text
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13 * button.k)
            font.weight: Font.Bold
            color: Theme.ink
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
