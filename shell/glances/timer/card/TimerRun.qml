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

    TimerFace {
        id: face

        x: 6
        y: 4
        done: body.done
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
            text: body.running ? qsTrId("glances.timerRun.endsAt").arg(Fmt.hm(new Date(Date.now() + TimerService.remaining))) : qsTrId("glances.timerRun.paused")
        }
        Column {
            spacing: 3
            visible: body.done

            Label {
                size: 19
                bold: true
                text: qsTrId("glances.timerRun.done").arg(TimerService.label)
            }
            Label {
                size: 12.5
                tnum: true
                color: Theme.inkDim
                text: qsTrId("glances.timerRun.finishedAt").arg(Fmt.clock(TimerService.duration / 1000)).arg(Fmt.hm(TimerService.doneAt))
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
                label: body.running ? qsTrId("glances.timerRun.pause") : qsTrId("glances.timerRun.resume")
                glyph: String.fromCodePoint(body.running ? 0xF03E4 : 0xF040A)
                onClicked: TimerService.togglePause()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                size: "pill"
                glyph: String.fromCodePoint(0xF0415)
                text: qsTrId("glances.timerRun.1Min")
                onClicked: TimerService.addMinute()
            }
            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                size: "lg"
                round: true
                label: qsTrId("glances.timerRun.reset")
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
                text: qsTrId("glances.timerRun.stop")
                onClicked: TimerService.stopAlarm()
            }
            PillButton {
                size: "pill"
                glyph: String.fromCodePoint(0xF0415)
                text: qsTrId("glances.timerRun.1Min")
                onClicked: TimerService.addMinute()
            }
        }
    }
}
