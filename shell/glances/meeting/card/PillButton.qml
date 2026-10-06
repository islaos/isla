// A card's pill button (mock .x-btn): optional glyph and a bold label on the fill; ghost and accent looks.
import QtQuick
import qs.services.state
import qs.ui

// 34 tall by default, padding 0 15, gap 7, 13.5 bold (14 here), glyph 17,
// on the fill (fill hover when lit), scaled to 0.96 while pressed. `look`
// "ghost" has no face and dim regular text; "accent" the accent face.
Rectangle {
    id: button

    property string glyph
    property string label
    property string look: ""
    property real fontSize: 14
    property real glyphSize: 17
    property real pad: 15

    signal clicked

    implicitWidth: line.implicitWidth + 2 * pad
    implicitHeight: 34
    radius: height / 2
    scale: mouse.pressed ? 0.96 : 1
    color: {
        const lit = mouse.containsMouse;
        if (look === "accent")
            return lit ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.12) : Theme.accent;
        if (look === "ghost")
            return lit ? Theme.fill : "transparent";
        return lit ? Theme.fillHover : Theme.fill;
    }

    Accessible.role: Accessible.Button
    Accessible.name: label

    Row {
        id: line

        readonly property color ink: button.look === "accent" ? Theme.inkOnAccent : button.look === "ghost" && !mouse.containsMouse ? Theme.inkDim : Theme.ink

        anchors.centerIn: parent
        spacing: 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            size: button.glyphSize
            color: line.ink
            text: button.glyph
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.label !== ""
            text: button.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(button.fontSize)
            font.weight: button.look === "ghost" ? Font.Normal : Font.Bold
            color: line.ink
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
