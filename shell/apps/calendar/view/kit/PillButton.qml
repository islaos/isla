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

    Rectangle {
        id: halo

        property real spread: Theme.reducedMotion ? 2 : 0

        anchors.centerIn: parent
        width: parent.width + 2 * spread
        height: parent.height + 2 * spread
        radius: height / 2
        color: "transparent"
        border.width: Theme.reducedMotion ? 2 : spread
        border.color: Qt.alpha(Theme.accent, Theme.reducedMotion ? 1 : 0.55 * (1 - spread / 6))
        visible: button.pulse
        z: -1

        SequentialAnimation on spread {
            running: button.pulse && !Theme.reducedMotion
            loops: Animation.Infinite

            NumberAnimation {
                from: 0
                to: 6
                duration: 800
                easing.type: Easing.InOutSine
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
