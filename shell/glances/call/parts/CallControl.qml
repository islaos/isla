// One of the call card's controls: a 52 px round button with its caption under it.
import QtQuick
import qs.services.state
import qs.ui

// Mock .x-ctrl: 92 wide, gap 6, caption 12 dim; the button on the fill,
// `tone` "on" (ink face, sheet glyph), "off" (danger tint, danger glyph),
// "danger" (solid danger) or "accept" (solid success fill).
Item {
    id: control

    property string glyph
    property string label
    property string tone: ""

    signal clicked

    implicitWidth: 92
    implicitHeight: face.height + 6 + caption.implicitHeight

    Accessible.role: Accessible.Button
    Accessible.name: label

    Rectangle {
        id: face

        anchors.horizontalCenter: parent.horizontalCenter
        width: 52
        height: 52
        radius: 26
        scale: mouse.pressed ? 0.96 : 1
        color: {
            const lit = mouse.containsMouse;
            switch (control.tone) {
            case "on":
                return Theme.ink;
            case "off":
                return Theme.dangerTint;
            case "danger":
                return lit ? Theme.mix(Theme.danger, Theme.inkOnDanger, 0.12) : Theme.danger;
            case "accept":
                return lit ? Theme.mix(Theme.successFill, Theme.inkOnSuccess, 0.12) : Theme.successFill;
            }
            return lit ? Theme.fillHover : Theme.fill;
        }

        Glyph {
            anchors.centerIn: parent
            size: 21
            color: {
                switch (control.tone) {
                case "on":
                    return Theme.sheet;
                case "off":
                    return Theme.danger;
                case "danger":
                    return Theme.inkOnDanger;
                case "accept":
                    return Theme.inkOnSuccess;
                }
                return Theme.ink;
            }
            text: control.glyph
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: control.clicked()
        }
    }

    Text {
        id: caption

        anchors.top: face.bottom
        anchors.topMargin: 6
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: control.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
