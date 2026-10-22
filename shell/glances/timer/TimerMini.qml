// The Timer bubble: a 16 px ring and mm:ss, or the ringing bell and 0:00.
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state
import qs.ui
import "../parts/format.js" as Fmt

Item {
    id: mini

    readonly property bool done: TimerService.state === "done"
    readonly property bool paused: TimerService.state === "paused"

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Ring {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            visible: !mini.done
            fraction: TimerService.duration > 0 ? TimerService.remaining / TimerService.duration : 0
            color: mini.paused ? Theme.inkFaint : Theme.accent
        }
        Glyph {
            id: bell

            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.accent
            text: String.fromCodePoint(0xF009E)
            visible: mini.done
            transformOrigin: Item.Top

            SequentialAnimation on rotation {
                running: mini.done && bell.visible && !Theme.reducedMotion
                loops: Animation.Infinite
                NumberAnimation { to: 14; duration: 165 }
                NumberAnimation { to: -12; duration: 165 }
                NumberAnimation { to: 6; duration: 165 }
                NumberAnimation { to: 0; duration: 165 }
                PauseAnimation { duration: 440 }
            }
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            tnum: true
            color: mini.paused ? Theme.inkDim : Theme.ink
            text: mini.done ? "0:00" : Fmt.face(TimerService.remaining)
        }
    }
}
