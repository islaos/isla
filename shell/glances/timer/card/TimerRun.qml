// The Timer tab while counting or ringing: the 112 px ring face beside the end time and the controls.
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state
import "../../parts/format.js" as Fmt

// Mock .x-tm-run: ring 112 (stroke 6), 18 px to the side column; counting:
// "ends at 13:46", pause (44, accent), +1 min (40), reset (44); ringing:
// the bell and 00:00 in the ring, "Tea done", Stop and +1 min.
Item {
    id: body

    readonly property bool done: TimerService.state === "done"
    readonly property bool running: TimerService.state === "running"

    width: parent ? parent.width : 0
    implicitHeight: 132

    Item {
        id: face

        x: 6
        y: 4
        width: 112
        height: 112

        Bell {
            anchors.fill: parent
            size: 112
            tint: false
            glyphShown: false
            ringing: body.done
            visible: body.done
        }
        Ring {
            anchors.fill: parent
            size: 112
            stroke: 6
            fraction: body.done ? 1 : TimerService.duration > 0 ? TimerService.remaining / TimerService.duration : 0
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
                ringing: body.done
                visible: body.done
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                size: body.done ? 15 : 28
                bold: true
                tnum: true
                font.letterSpacing: body.done ? 0 : -0.5
                color: body.done ? Theme.accent : Theme.ink
                text: body.done ? "00:00" : Fmt.face(TimerService.remaining)
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 12.5
                color: Theme.inkDim
                text: TimerService.label
                visible: !body.done
            }
        }
    }

    Column {
        x: face.x + face.width + 18
        anchors.verticalCenter: face.verticalCenter
        width: parent.width - x - 6
        spacing: 12

        Label {
            size: 13
            tnum: true
            color: Theme.inkDim
            visible: !body.done
            text: body.running ? "ends at " + Fmt.hm(new Date(Date.now() + TimerService.remaining)) : "paused"
        }
        Column {
            spacing: 3
            visible: body.done

            Label {
                size: 19
                bold: true
                text: TimerService.label + " done"
            }
            Label {
                size: 12.5
                tnum: true
                color: Theme.inkDim
                text: Fmt.clock(TimerService.duration / 1000) + " finished at " + Fmt.hm(TimerService.doneAt)
            }
        }
        Row {
            spacing: 8
            visible: !body.done

            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                size: "lg"
                round: true
                accent: true
                label: body.running ? "Pause" : "Resume"
                glyph: String.fromCodePoint(body.running ? 0xF03E4 : 0xF040A)
                onClicked: TimerService.togglePause()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                size: "pill"
                glyph: String.fromCodePoint(0xF0415)
                text: "+1 min"
                onClicked: TimerService.addMinute()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                size: "lg"
                round: true
                label: "Reset"
                glyph: String.fromCodePoint(0xF0709)
                onClicked: TimerService.reset()
            }
        }
        Row {
            spacing: 8
            visible: body.done

            PillButton {
                size: "pill"
                accent: true
                glyph: String.fromCodePoint(0xF04DB)
                text: "Stop"
                onClicked: TimerService.stopAlarm()
            }
            PillButton {
                size: "pill"
                glyph: String.fromCodePoint(0xF0415)
                text: "+1 min"
                onClicked: TimerService.addMinute()
            }
        }
    }
}
