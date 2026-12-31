pragma ComponentBehavior: Bound

// The Alarm tab: each alarm's time, its days and an on switch (TimerService.alarms).
import QtQuick
import qs.glances.parts
import qs.services.island
import qs.services.state

// Mock .x-alarm: 60 tall rows on the raised surface, r20; time 24 bold,
// days 13 dim, a 40 x 24 switch. Without alarms a dim line says so.
Item {
    width: parent ? parent.width : 0
    implicitHeight: Math.max(132, list.implicitHeight)

    Column {
        id: list

        width: parent.width
        spacing: 6

        Repeater {
            model: TimerService.alarms

            Rectangle {
                id: alarm

                required property var modelData
                required property int index

                width: list.width
                height: 60
                radius: 20
                color: Theme.raised

                Label {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    size: 24
                    bold: true
                    tnum: true
                    text: alarm.modelData.time
                }
                Label {
                    x: 96
                    anchors.verticalCenter: parent.verticalCenter
                    size: 13
                    color: Theme.inkDim
                    text: alarm.modelData.days
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 24
                    radius: 12
                    color: alarm.modelData.on ? Theme.accent : Theme.fillPress

                    Accessible.role: Accessible.CheckBox
                    Accessible.name: qsTrId("glances.alarmBody.alarmAt").arg(alarm.modelData.time)
                    Accessible.checked: alarm.modelData.on

                    Rectangle {
                        x: alarm.modelData.on ? 19 : 3
                        y: 3
                        width: 18
                        height: 18
                        radius: 9
                        color: Theme.knob

                        Behavior on x {
                            NumberAnimation {
                                duration: Theme.reducedMotion ? 0 : 200
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: TimerService.setAlarm(alarm.index, !alarm.modelData.on)
                    }
                }
            }
        }
    }

    Label {
        anchors.centerIn: parent
        size: 13.5
        color: Theme.inkDim
        text: qsTrId("glances.alarmBody.noAlarms")
        visible: TimerService.alarms.length === 0
    }
}
