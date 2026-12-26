// A card button (mock .x-btn): glyph and label on a fill or the accent, in the card sizes, or a round icon button.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// size: "sm" 28 (pad 12), "md" 34 (pad 15), "pill" 40 (pad 16), "lg" 44
// (pad 20). `round` makes it a circle of the height (40, or 44 with lg);
// `bare` drops the fill (30 wide icon); `accent` fills it with the accent;
// `on` paints a bare glyph in the accent.
Item {
    id: button

    property string glyph
    property string text
    property string size: "md"
    property bool accent: false
    property bool round: false
    property bool bare: false
    property bool on: false
    // A chosen option among chips: the accent's tint under accent ink.
    property bool tinted: false
    property string label: text

    signal clicked

    readonly property real h: size === "sm" ? 28 : size === "pill" ? 40 : size === "lg" ? 44 : (round ? 40 : 34)
    readonly property real pad: size === "sm" ? 12 : size === "pill" ? 16 : size === "lg" ? 20 : 15
    readonly property real textSize: size === "sm" ? 12.5 : size === "lg" ? 14.5 : 13.5
    readonly property real glyphSize: size === "sm" ? 15 : 17
    readonly property color ink: accent ? Theme.inkOnAccent : on || tinted ? Theme.accent : Theme.ink

    implicitHeight: h
    implicitWidth: round ? h : bare ? 30 : content.implicitWidth + 2 * pad

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: button.clicked()

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        scale: mouse.pressed ? 0.96 : 1
        color: {
            if (button.bare)
                return mouse.containsMouse ? Theme.fill : Qt.alpha(Theme.fill, 0);
            if (button.tinted)
                return Theme.accentTint2;
            return mouse.containsMouse ? Theme.fillHover : Theme.fill;
        }

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        // The accent face fades in by opacity over the fill.
        HoverFill {
            anchors.fill: parent
            radius: parent.radius
            color: mouse.containsMouse ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.12) : Theme.accent
            on: button.accent
            duration: 120

            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }

        Row {
            id: content

            anchors.centerIn: parent
            spacing: button.size === "sm" ? 6 : 7

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: button.glyphSize
                text: button.glyph
                color: button.ink
                visible: button.glyph !== ""
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                size: button.textSize
                bold: true
                text: button.text
                color: button.ink
                visible: button.text !== ""
            }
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
