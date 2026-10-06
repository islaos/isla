pragma ComponentBehavior: Bound

// The week's 38 px day header: "Tue" and the date per column, today in an accent circle, past dates dim.
import QtQuick
import qs.services.state
import qs.services.system
import "../calendar-days.js" as Days

Row {
    id: head

    required property var days
    required property real columnWidth

    height: 38
    leftPadding: 44

    Repeater {
        model: head.days

        Item {
            id: cell

            required property var modelData
            readonly property bool today: Days.sameDay(modelData, Clock.now)
            readonly property bool past: modelData < Days.dayOf(Clock.now)

            width: head.columnWidth
            height: head.height

            Row {
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Days.dayName(cell.modelData.getDay())
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    font.weight: cell.today ? Font.Bold : Font.Normal
                    color: cell.today ? Theme.accent : Theme.inkDim
                    renderType: Theme.textRendering
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(26, number.implicitWidth + 10)
                    height: 26
                    radius: 13
                    color: cell.today ? Theme.accent : "transparent"

                    Text {
                        id: number

                        anchors.centerIn: parent
                        text: cell.modelData.getDate()
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(14)
                        font.weight: Font.Bold
                        color: cell.today ? Theme.inkOnAccent : cell.past ? Theme.inkDim : Theme.ink
                        renderType: Theme.textRendering
                    }
                }
            }
        }
    }
}
