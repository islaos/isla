// The Stopwatch tab: the elapsed time large, start or pause, Reset.
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state
import "../../parts/format.js" as Fmt

Item {
    width: parent ? parent.width : 0
    implicitHeight: 132

    Column {
        x: 4
        y: 2
        width: parent.width - 8
        spacing: 12

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            topPadding: 6
            height: 52
            verticalAlignment: Text.AlignBottom
            size: 46
            bold: true
            tnum: true
            font.letterSpacing: -1
            text: Fmt.mmss(Math.floor(TimerService.swElapsed / 1000))
        }
        Row {
            width: parent.width
            spacing: 8

            PillButton {
                width: parent.width - zero.width - 8
                size: "lg"
                accent: true
                glyph: TimerService.swRunning ? Theme.glyph.pause : Theme.glyph.play
                text: TimerService.swRunning ? qsTrId("glances.stopwatchBody.pause") : TimerService.swElapsed > 0 ? qsTrId("glances.stopwatchBody.resume") : qsTrId("glances.stopwatchBody.start")
                onClicked: TimerService.swToggle()
            }
            PillButton {
                id: zero

                size: "lg"
                glyph: String.fromCodePoint(0xF0709)
                text: qsTrId("glances.stopwatchBody.reset")
                onClicked: TimerService.swReset()
            }
        }
    }
}
