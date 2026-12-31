// The Timer row: idle (Timer and the presets), counting (ring, mm:ss, label, pause) or ringing (56 px, Stop and +1 min).
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.glances.timer.card
import qs.services.island
import qs.services.state
import qs.ui
import "../parts/format.js" as Fmt

// Mock rows: idle 32 (about 183 wide), counting 32 (142), done 56 / r26
// (347, padding 0 16 0 10, 12 between parts).
GlanceRow {
    id: row

    readonly property string timerState: TimerService.state
    readonly property bool done: timerState === "done"
    readonly property bool paused: timerState === "paused"
    readonly property Item shape: done ? ringing : timerState === "idle" ? idle : counting

    implicitWidth: shape.implicitWidth + (done ? 26 : 28)
    implicitHeight: done ? 56 : 32
    radius: done ? 26 : 16

    Row {
        id: idle

        anchors.centerIn: parent
        spacing: 8
        visible: row.timerState === "idle"

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme.accent
            text: String.fromCodePoint(0xF051B)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: qsTrId("glances.timerRow.timer")
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.inkDim
            text: qsTrId("glances.timerRow.51025Min")
        }
    }

    Row {
        id: counting

        anchors.centerIn: parent
        spacing: 8
        visible: row.timerState === "running" || row.paused

        Ring {
            anchors.verticalCenter: parent.verticalCenter
            size: 18
            fraction: TimerService.duration > 0 ? TimerService.remaining / TimerService.duration : 0
            color: row.paused ? Theme.inkFaint : Theme.accent
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            tnum: true
            color: row.paused ? Theme.inkDim : Theme.accent
            text: Fmt.face(TimerService.remaining)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: TimerService.label
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 13
            color: Theme.inkDim
            text: String.fromCodePoint(row.paused ? 0xF040A : 0xF03E4)
        }
    }

    Row {
        id: ringing

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        visible: row.done

        Bell {
            anchors.verticalCenter: parent.verticalCenter
            ringing: row.done
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Label {
                bold: true
                text: qsTrId("glances.timerRow.done").arg(TimerService.label)
            }
            Label {
                size: 12
                tnum: true
                color: Theme.inkDim
                text: qsTrId("glances.timerRow.finishedAt").arg(Fmt.clock(TimerService.duration / 1000)).arg(Fmt.hm(TimerService.doneAt))
            }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 6
            spacing: 6

            PillButton {
                size: "sm"
                accent: true
                text: qsTrId("glances.timerRow.stop")
                onClicked: TimerService.stopAlarm()
            }
            PillButton {
                size: "sm"
                text: qsTrId("glances.timerRow.1Min")
                onClicked: TimerService.addMinute()
            }
        }
    }
}
