// The running timer's 112 px face: the progress ring with the remaining time and label, or the ringing bell and 00:00 once done.
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state
import "../../parts/format.js" as Fmt

Item {
    id: face

    property bool done: false

    width: 112
    height: 112

    Bell {
        anchors.fill: parent
        size: 112
        tint: false
        glyphShown: false
        ringing: face.done
        visible: face.done
    }
    Ring {
        anchors.fill: parent
        size: 112
        stroke: 6
        fraction: face.done ? 1 : TimerService.duration > 0 ? TimerService.remaining / TimerService.duration : 0
        color: TimerService.state === "paused" ? Theme.inkFaint : Theme.accent
        trackColor: Theme.fillPress
    }
    Column {
        anchors.centerIn: parent
        spacing: 2

        Bell {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 32
            glyphSize: 30
            disc: false
            ringing: face.done
            visible: face.done
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            size: face.done ? 15 : 28
            bold: true
            tnum: true
            font.letterSpacing: face.done ? 0 : -0.5
            color: face.done ? Theme.accent : Theme.ink
            text: face.done ? "00:00" : Fmt.face(TimerService.remaining)
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 12.5
            color: Theme.inkDim
            text: TimerService.label
            visible: !face.done
        }
    }
}
