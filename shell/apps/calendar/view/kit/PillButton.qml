// The calendar app's pill button (34, small 28): fill, accent or ghost, with an optional glyph, key cap and pulse.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.wave

Rectangle {
    id: button

    property string text
    property string glyph
    property string key
    property bool accent: false
    property bool ghost: false
    property bool small: false
    // The app's buttons inherit the regular weight (the mock's `.ca button { font: inherit }`).
    property bool bold: false
    // The Join pulse: an accent halo every 1.6 s (a steady ring under reduced motion).
    property bool pulse: false
    // Dimmed and inert (the mock's disabled Today).
    property bool disabled: false
    property color textColor: accent ? Theme.inkOnAccent : (ghost && !mouse.containsMouse ? Theme.inkDim : Theme.ink)
    readonly property bool hovered: mouse.containsMouse && !disabled
    readonly property bool pulsing: pulse && visible && !Theme.reducedMotion

    signal clicked

    implicitWidth: row.implicitWidth + (small ? 24 : 30)
    implicitHeight: small ? 28 : 34
    radius: height / 2
    color: accent ? (hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : hovered ? (ghost ? Theme.fill : Theme.fillHover) : ghost ? "transparent" : Theme.fill
    scale: mouse.pressed && !disabled ? 0.96 : 1
    opacity: disabled ? 0.45 : 1

    Accessible.role: Accessible.Button
    Accessible.name: text

    // The Join pulse: a ring 0 to 6 px out, fading from 0.55, 0.8 s, then
    // 0.8 s still; a steady 2 px accent ring under reduced motion. Its
    // margins, border and opacity are animated directly, on this window's
    // frames only (WaveLoop).
    Rectangle {
        id: halo

        anchors.fill: parent
        // Qt clamps a radius to half the smaller side: a pill at any size.
        radius: 1000
        color: "transparent"
        border.color: Theme.reducedMotion ? Theme.accent : Qt.alpha(Theme.accent, 0.55)
        visible: button.pulse
        z: -1

        WaveLoop {
            target: halo
            prop: "anchors.margins"
            keys: [0, -6, -6]
            durations: [800, 800]
            easings: [Easing.InOutSine, Easing.Linear]
            rest: Theme.reducedMotion ? -2 : 0
            running: button.pulsing
        }
        WaveLoop {
            target: halo
            prop: "border.width"
            keys: [0, 6, 6]
            durations: [800, 800]
            easings: [Easing.InOutSine, Easing.Linear]
            rest: Theme.reducedMotion ? 2 : 0
            running: button.pulsing
        }
        WaveLoop {
            target: halo
            prop: "opacity"
            keys: [1, 0, 0]
            durations: [800, 800]
            easings: [Easing.InOutSine, Easing.Linear]
            rest: 1
            running: button.pulsing
        }
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: button.small ? 6 : 7

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            text: button.glyph
            size: button.small ? 15 : 16
            color: button.textColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.text !== ""
            text: button.text
            font.family: Theme.font
            font.pointSize: Theme.pt(button.small ? 12.5 : 13)
            font.weight: button.bold ? Font.Bold : Font.Normal
            color: button.textColor
            renderType: Theme.textRendering
        }
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.key !== ""
            key: button.key
            color: button.accent ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.18) : Theme.fillHover
            textColor: button.textColor
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: button.disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: if (!button.disabled)
            button.clicked()
    }

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }
}
