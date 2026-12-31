pragma ComponentBehavior: Bound

// The calendar widget's Large form: the day of the next event and up to three of its events.
import QtQuick
import qs.glances.parts
import qs.services.calendar
import qs.services.state
import "../widgets/fmt.js" as Fmt

Item {
    id: day

    property var next: null
    property string quiet

    readonly property bool tomorrow: next !== null && Calendar.tomorrow.some(e => e.id === next.id)
    readonly property var events: next === null ? [] : Array.from(tomorrow ? Calendar.tomorrow : Calendar.today).filter(e => !e.allDay && e.response !== "declined" && e.end >= next.end).slice(0, 3)

    Column {
        x: 14
        y: 10
        width: parent.width - 28
        spacing: 4

        Label {
            size: 11
            color: Theme.inkDim
            text: day.next ? Fmt.dateLong(day.next.start) : qsTrId("glances.calendarDay.calendar")
        }

        Label {
            visible: day.events.length === 0
            size: 13
            text: day.quiet
        }

        Repeater {
            model: day.events

            delegate: Item {
                id: row

                required property var modelData

                width: parent.width
                height: 30

                Rectangle {
                    y: 2
                    width: 3
                    height: 26
                    radius: 2
                    color: row.modelData.color || Theme.accent
                }

                Label {
                    x: 11
                    width: parent.width - x
                    elide: Text.ElideRight
                    size: 13
                    bold: true
                    text: row.modelData.title
                    textFormat: Text.PlainText
                }

                Label {
                    x: 11
                    y: 16
                    size: 11
                    color: Theme.inkDim
                    text: Fmt.span(row.modelData)
                }
            }
        }
    }
}
