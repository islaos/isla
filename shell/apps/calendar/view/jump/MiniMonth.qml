pragma ComponentBehavior: Bound

// The jump popover's mini month: S M T W T F S (locale order), 32 px days with up to 3 calendar dots, today in the accent, the target filled.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import "../calendar-days.js" as Days

Grid {
    id: mini

    required property date month
    required property date viewDay
    property var target: null

    signal picked(date day)

    readonly property real cellWidth: width / 7

    columns: 7
    rowSpacing: 2

    Repeater {
        model: Days.weekdays().map(i => Days.dayName(i, true))

        Text {
            required property string modelData

            width: mini.cellWidth
            height: 20
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: modelData
            font.family: Theme.font
            font.pointSize: Theme.pt(10.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Repeater {
        model: Days.monthGrid(mini.month)

        Rectangle {
            id: day

            required property var modelData
            readonly property bool isTarget: !!mini.target && Days.sameDay(modelData, mini.target)
            readonly property bool today: Days.sameDay(modelData, Clock.now)
            readonly property var colors: {
                const out = [];
                for (const e of CalendarStore.revision >= 0 ? CalendarStore.eventsOn(modelData) : [])
                    if (out.indexOf("" + e.color) < 0 && out.length < 3)
                        out.push("" + e.color);
                return out;
            }

            width: mini.cellWidth
            height: 32
            radius: 10
            color: isTarget ? Theme.accent : mouse.containsMouse ? Theme.fillHover : "transparent"
            border.width: Days.sameDay(modelData, mini.viewDay) && !isTarget ? 1 : 0
            border.color: Qt.alpha(Theme.ink, 0.28)

            Column {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: day.modelData.getDate()
                    font.family: Theme.font
                    font.pointSize: Theme.pt(12.5)
                    font.weight: day.today || day.isTarget ? Font.Bold : Font.Normal
                    color: day.isTarget ? Theme.inkOnAccent : day.today ? Theme.accent : day.modelData.getMonth() !== mini.month.getMonth() ? Theme.inkFaint : Theme.ink
                    renderType: Theme.textRendering
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 4
                    spacing: 2

                    Repeater {
                        model: day.colors

                        Rectangle {
                            required property string modelData

                            width: 4
                            height: 4
                            radius: 2
                            color: day.isTarget ? Theme.inkOnAccent : modelData
                        }
                    }
                }
            }
            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: mini.picked(day.modelData)
            }
        }
    }
}
