pragma ComponentBehavior: Bound

// The timer widget: what is left, started and paused in place, with presets at Large.
import QtQuick
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.island
import qs.services.state
import qs.ui
import "../parts/format.js" as Fmt

SizedWidget {
    id: widget

    readonly property bool running: TimerService.state === "running"
    readonly property string face: TimerService.state === "done" ? "0:00" : Fmt.face(TimerService.remaining)
    readonly property string action: running ? qsTrId("glances.timerWidget.pauseTimer") : qsTrId("glances.timerWidget.startTimer")

    // Idle starts the last duration, a ringing one is stopped.
    function toggle() {
        if (TimerService.state === "done")
            TimerService.stopAlarm();
        else if (TimerService.state === "idle")
            TimerService.start(TimerService.duration);
        else
            TimerService.togglePause();
    }

    smallForm: Component {
        Item {
            TileStat {
                glyph: widget.running ? Theme.glyph.pause : String.fromCodePoint(0xF13AB)
                glyphColor: Theme.accent
                value: widget.face
                title: qsTrId("glances.timerWidget.timer")
            }

            TileTap {
                label: widget.action
                onClicked: widget.toggle()
            }
        }
    }

    wideForm: Component {
        WideLine {
            title: widget.face
            sub: qsTrId("glances.timerWidget.timer")
            captioned: true

            PillButton {
                anchors.verticalCenter: parent.verticalCenter
                size: "sm"
                round: true
                enabled: TimerService.state !== "idle"
                opacity: enabled ? 1 : 0.4
                text: "+1"
                label: qsTrId("glances.timerWidget.addOneMinute")
                onClicked: TimerService.addMinute()
            }

            CircleButton {
                diameter: 32
                on: widget.running
                glyph: widget.running ? Theme.glyph.pause : Theme.glyph.play
                label: widget.action
                onClicked: widget.toggle()
            }
        }
    }

    largeForm: Component {
        TimerDial {
            host: widget
        }
    }
}
