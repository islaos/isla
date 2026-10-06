// One of the huddle card's pill buttons: glyph and label on the fill, red tint when off, red for Leave.
import QtQuick
import qs.services.state
import qs.ui

// A 34 tall pill button: glyph 15 and a 13 bold label (12.5 in the mock; Qt pixel sizes are whole) on the fill,
// lighter on hover, pressed to 0.96. `tone` "off" is the red tint with red
// ink (muted, sharing); "danger" starts tinted and turns solid red with
// inkOnDanger on hover (Leave).
Rectangle {
    id: action

    property string glyph
    property string label
    property string tone: ""
    readonly property bool lit: mouse.containsMouse || mouse.pressed

    signal clicked

    height: 34
    radius: 17
    color: {
        if (tone === "danger")
            return lit ? Theme.danger : Theme.dangerTint;
        if (tone === "off")
            return Qt.alpha(Theme.danger, lit ? 0.3 : 0.22);
        return lit ? Theme.fillHover : Theme.fill;
    }
    scale: mouse.pressed ? 0.96 : 1

    Accessible.role: Accessible.Button
    Accessible.name: label

    Behavior on color {
        ColorAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 140
            easing.type: Easing.OutCubic
        }
    }

    Row {
        id: content

        // Danger text on its tint moves toward ink to keep AA (light danger on the tint is 3.3:1).
        readonly property color ink: action.tone === "danger" && action.lit ? Theme.inkOnDanger : action.tone !== "" ? Theme.mix(Theme.danger, Theme.ink, 0.35) : Theme.ink

        anchors.centerIn: parent
        spacing: 5

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: content.ink
            text: action.glyph
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: action.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: content.ink
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: action.clicked()
    }
}
