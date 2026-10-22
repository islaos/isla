// The calendar's pill button (mock .c-pbtn): glyph, bold label, key cap and tail glyph, in plain, accent or ghost, with the Join pulse.
import QtQuick
import qs.services.state
import qs.ui

// Sizes: "sm" 28 (pad 12, 12.5 px, glyph 15, gap 6), "md" 34 (pad 15,
// 13 px, glyph 16, gap 7), "lg" 44 (pad 22, 15 px, glyph 19); a parent may
// set any height (the card footer's 40). `look` "accent" fills it with the
// accent and on-accent ink; "ghost" has no face and dim regular text
// (fill and ink on hover). `pulse` (Join until the start): a 6 px accent
// halo that fades, 1.6 s; a steady 2 px accent ring under reduced motion.
Item {
    id: button

    property string glyph
    property string text
    property string tail
    property string keyCap
    property string size: "md"
    property string look: ""
    property bool pulse: false
    // The leading glyph turns (a retry in progress), 0.9 s a turn.
    property bool spin: false
    property real pad: size === "sm" ? 12 : size === "lg" ? 22 : 15
    property real textSize: size === "sm" ? 12.5 : size === "lg" ? 15 : 13
    property real halo: 0

    signal clicked

    readonly property real glyphSize: size === "sm" ? 15 : size === "lg" ? 19 : 16
    readonly property bool hovered: mouse.containsMouse
    readonly property color ink: look === "accent" ? Theme.inkOnAccent : look === "ghost" && !hovered ? Theme.inkDim : Theme.ink

    implicitHeight: size === "sm" ? 28 : size === "lg" ? 44 : 34
    implicitWidth: line.implicitWidth + 2 * pad

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()

    SequentialAnimation on halo {
        running: button.pulse && button.visible && !Theme.reducedMotion
        loops: Animation.Infinite

        NumberAnimation {
            from: 0
            to: 1
            duration: 1600
            easing.type: Easing.InOutSine
        }
    }
    // The pulse (box-shadow keyframes): out to 6 px while fading from 0.55
    // alpha at mid cycle, back in by the end.
    Rectangle {
        readonly property real k: Math.sin(Math.PI * button.halo)
        readonly property real grow: Theme.reducedMotion ? 2 : 6 * k

        anchors.centerIn: face
        visible: button.pulse
        width: face.width + 2 * grow
        height: face.height + 2 * grow
        radius: height / 2
        color: Theme.reducedMotion ? Theme.accent : Qt.alpha(Theme.accent, 0.55 * (1 - k))
    }

    Rectangle {
        id: face

        anchors.fill: parent
        radius: Math.min(height, width) / 2
        scale: mouse.pressed ? 0.96 : 1
        color: {
            if (button.look === "accent")
                return button.hovered ? Theme.mix(Theme.accent, Theme.ink, 0.08) : Theme.accent;
            if (button.look === "ghost")
                return button.hovered ? Theme.fill : "transparent";
            return button.hovered ? Theme.fillHover : Theme.fill;
        }

        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }
    }

    Row {
        id: line

        anchors.centerIn: parent
        scale: face.scale
        spacing: button.size === "sm" ? 6 : 7

        Glyph {
            id: lead

            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            size: button.glyphSize
            color: button.ink
            text: button.glyph
            rotation: 0

            RotationAnimation on rotation {
                running: button.spin && lead.visible && !Theme.reducedMotion
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 900
                onStopped: lead.rotation = 0
            }
        }
        CalText {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.text !== ""
            size: button.textSize
            bold: button.look !== "ghost"
            color: button.ink
            text: button.text
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.keyCap !== ""
            width: Math.max(18, cap.implicitWidth + 10) + 2
            height: 18
            radius: 5
            color: Qt.alpha(button.ink, 0.14)

            CalText {
                id: cap

                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 1
                size: 10.5
                bold: true
                color: button.ink
                text: button.keyCap
            }
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.tail !== ""
            size: button.glyphSize
            color: button.ink
            text: button.tail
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
