// The calendar's round glyph button (mock .c-btn): 28, 34 or 40 on the fill, bare or accent.
import QtQuick
import qs.services.state
import qs.ui

// "sm" 28 (glyph 15), "md" 34 (17), "lg" 40 (19). `bare` has no face
// (fill on hover); `accent` the accent disc; `dim` the glyph in ink dim.
Item {
    id: button

    property string glyph
    property string label
    property string size: "md"
    property bool bare: false
    property bool accent: false
    property bool dim: false
    property color tint: accent ? Theme.inkOnAccent : dim ? Theme.inkDim : Theme.ink
    property real glyphSize: size === "sm" ? 15 : size === "lg" ? 19 : 17

    signal clicked

    implicitWidth: size === "sm" ? 28 : size === "lg" ? 40 : 34
    implicitHeight: implicitWidth

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: button.clicked()

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        scale: mouse.pressed ? 0.94 : 1
        color: {
            if (button.accent)
                return mouse.containsMouse ? Theme.mix(Theme.accent, Theme.ink, 0.08) : Theme.accent;
            if (button.bare)
                return mouse.containsMouse ? Theme.fill : "transparent"; // i18n: not text
            return mouse.containsMouse ? Theme.fillHover : Theme.fill;
        }

        Glyph {
            anchors.centerIn: parent
            size: button.glyphSize
            color: button.tint
            text: button.glyph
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
