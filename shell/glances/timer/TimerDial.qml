pragma ComponentBehavior: Bound

// The timer widget's Large form: the big count and its bar, three presets and play.
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state
import qs.ui

Item {
    id: dial

    required property var host

    Column {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 108
        spacing: 10

        Label {
            size: 44
            bold: true
            tnum: true
            text: dial.host.face
        }

        Rectangle {
            width: parent.width
            height: 6
            radius: 3
            color: Theme.fill

            Rectangle {
                width: TimerService.duration > 0 ? parent.width * Math.min(1, TimerService.remaining / TimerService.duration) : 0
                height: parent.height
                radius: 3
                color: Theme.accent
            }
        }

        Row {
            spacing: 6

            Repeater {
                model: [5, 15, 25]

                delegate: PillButton {
                    required property int modelData

                    size: "sm"
                    enabled: TimerService.state === "idle"
                    opacity: enabled ? 1 : 0.4
                    text: qsTrId("glances.timerDial.min").arg(modelData)
                    label: qsTrId("glances.timerDial.setNMinuteS", modelData)
                    tinted: TimerService.duration === modelData * 60000
                    onClicked: {
                        TimerService.duration = modelData * 60000;
                        TimerService.reset();
                    }
                }
            }
        }
    }

    CircleButton {
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        diameter: 56
        on: dial.host.running
        glyph: dial.host.running ? Theme.glyph.pause : Theme.glyph.play
        label: dial.host.action
        onClicked: dial.host.toggle()
    }
}
