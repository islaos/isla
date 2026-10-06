// Entrar: an accent pill with the video glyph that joins the meeting, pulsing an accent halo at the start.
import QtQuick
import qs.glances.call.parts
import qs.services.state
import qs.ui

// The row's Entrar (mock .f-join: 40 tall, padding 0 18 0 14, radius 20,
// 14 bold, glyph 18) and the waiting room's (44 tall, 15 bold, glyph
// 19). `pulsing` (T0) grows a 7 px halo that fades, 1.6 s a cycle; a
// steady 2 px ring under reduced motion.
Rectangle {
    id: join

    property bool pulsing: false
    property real fontSize: 14
    property real glyphSize: 18
    property real halo: 0

    signal clicked

    implicitWidth: line.implicitWidth + 32
    implicitHeight: 40
    radius: height / 2
    color: mouse.containsMouse ? Theme.mix(Theme.accent, Theme.inkOnAccent, 0.12) : Theme.accent
    scale: mouse.pressed ? 0.96 : 1

    Accessible.role: Accessible.Button
    Accessible.name: "Entrar"

    SequentialAnimation on halo {
        running: join.pulsing && join.visible && !Theme.reducedMotion
        loops: Animation.Infinite

        NumberAnimation {
            from: 0
            to: 1
            duration: 800
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: 800
            easing.type: Easing.InOutSine
        }
    }

    Rectangle {
        anchors.centerIn: parent
        visible: join.pulsing
        width: parent.width + (Theme.reducedMotion ? 4 : 14 * join.halo)
        height: parent.height + (Theme.reducedMotion ? 4 : 14 * join.halo)
        radius: height / 2
        color: "transparent"
        border.width: Theme.reducedMotion ? 2 : 7 * join.halo
        border.color: Qt.alpha(Theme.accent, Theme.reducedMotion ? 1 : 0.6 * (1 - join.halo))
    }

    Row {
        id: line

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -2
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: join.glyphSize
            color: Theme.inkOnAccent
            text: LiveStyle.video
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Entrar"
            font.family: Theme.font
            font.pixelSize: Theme.fs(join.fontSize)
            font.weight: Font.Bold
            color: Theme.inkOnAccent
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: join.clicked()
    }
}
