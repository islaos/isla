pragma ComponentBehavior: Bound

// The Timer card: Timer, Stopwatch and Alarm tabs over the shared TimerService; idle, counting or ringing.
import QtQuick
import qs.glances.parts
import qs.glances.timer.card
import qs.services.island
import qs.services.state
import "../parts/format.js" as Fmt

// Mock x_timer (420 x 258 counting, r34): head, tabs (26 px on the raised
// surface, r16, the chosen one on the accent tint), then the body of the
// tab: Timer draws idle, counting or ringing from the service and swaps
// when its state changes.
CardBody {
    id: card

    property int tab: 0
    readonly property string timerState: TimerService.state
    readonly property var subs: ({
            idle: qsTrId("glances.timerCard.pickATime").arg(TimerService.label),
            done: qsTrId("glances.timerCard.theAlarmIsRinging"),
            stopwatch: TimerService.swRunning ? qsTrId("glances.timerCard.stopwatchRunning") : qsTrId("glances.timerCard.stopwatchStopped"),
            alarm: alarmLine()
        })

    function alarmLine() {
        const on = TimerService.alarms.filter(a => a.on).length;
        return on ? qsTrId("glances.timerCard.nAlarmSOn", on) : qsTrId("glances.timerCard.noAlarmsOn");
    }

    function sub() {
        if (tab === 1)
            return subs.stopwatch;
        if (tab === 2)
            return subs.alarm;
        return subs[timerState] ?? TimerService.label + ", " + Fmt.clock(TimerService.duration / 1000);
    }

    Section {
        shown: card.shown
        delay: 60

        CardHead {
            glyph: String.fromCodePoint(0xF13AB)
            title: qsTrId("glances.timerCard.timer")
            sub: card.sub()
            back: card.fromPanel
            onFold: card.closeRequested()
        }
    }

    Section {
        shown: card.shown
        delay: 100

        Rectangle {
            width: parent.width
            height: 32
            radius: 16
            color: Theme.raised

            Row {
                x: 3
                y: 3
                spacing: 2

                Repeater {
                    model: [qsTrId("glances.timerCard.timer"), qsTrId("glances.timerCard.stopwatch"), qsTrId("glances.timerCard.alarm")]

                    Rectangle {
                        id: tabItem

                        required property string modelData
                        required property int index
                        readonly property bool on: card.tab === index

                        width: (card.width - 24 - 6 - 4) / 3
                        height: 26
                        radius: 13
                        color: on ? Theme.accentTint2 : "transparent"

                        Label {
                            anchors.centerIn: parent
                            size: 12.5
                            bold: tabItem.on
                            color: tabItem.on || tabMouse.containsMouse ? Theme.ink : Theme.inkDim
                            text: tabItem.modelData
                        }
                        MouseArea {
                            id: tabMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: card.tab = tabItem.index
                        }
                    }
                }
            }
        }
    }

    Section {
        shown: card.shown
        delay: 140

        Loader {
            width: parent.width
            sourceComponent: card.tab === 1 ? stopwatch : card.tab === 2 ? alarms : card.timerState === "idle" ? idle : run
        }
    }

    Component {
        id: run

        TimerRun {}
    }
    Component {
        id: idle

        TimerIdle {}
    }
    Component {
        id: stopwatch

        StopwatchBody {}
    }
    Component {
        id: alarms

        AlarmBody {}
    }
}
