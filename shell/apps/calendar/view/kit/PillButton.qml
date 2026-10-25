// The calendar app's pill button (34, small 28): fill, accent or ghost, with an optional glyph, key cap and pulse.
import QtQuick
import qs.services.state
import qs.ui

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
    property color textColor: accent ? Theme.inkOnAccent : (ghost && !mouse.containsMouse ? Theme.inkDim : Theme.ink)
    readonly property bool hovered: mouse.containsMouse

    signal clicked

    implicitWidth: row.implicitWidth + (small ? 24 : 30)
    implicitHeight: small ? 28 : 34
    radius: height / 2
    color: accent ? (hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : hovered ? (ghost ? Theme.fill : Theme.fillHover) : ghost ? "transparent" : Theme.fill
    scale: mouse.pressed ? 0.96 : 1

    Accessible.role: Accessible.Button
    Accessible.name: text

    // The Join pulse: a ring 0 to 6 px out, fading from 0.55, 0.8 s, then
    // 0.8 s still; a steady 2 px accent ring under reduced motion. Its
    // margins, border and opacity are animated directly, so no script runs
    // per frame.
    Rectangle {
        id: halo

        anchors.fill: parent
        anchors.margins: Theme.reducedMotion ? -2 : 0
        // Qt clamps a radius to half the smaller side: a pill at any size.
        radius: 1000
        color: "transparent"
        border.width: Theme.reducedMotion ? 2 : 0
        border.color: Theme.reducedMotion ? Theme.accent : Qt.alpha(Theme.accent, 0.55)
        visible: button.pulse
        z: -1

        SequentialAnimation {
            running: button.pulse && !Theme.reducedMotion
            loops: Animation.Infinite
            onStopped: halo.opacity = 1

            ParallelAnimation {
                NumberAnimation {
                    target: halo
                    property: "anchors.margins"
                    from: 0
                    to: -6
                    duration: 800
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: halo
                    property: "border.width"
                    from: 0
                    to: 6
                    duration: 800
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: halo
                    property: "opacity"
                    from: 1
                    to: 0
                    duration: 800
                    easing.type: Easing.InOutSine
                }
            }
            PauseAnimation {
                duration: 800
            }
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
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }

    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }
}
