pragma ComponentBehavior: Bound
// The form's date popover: a 236 px month (locale week start) with today in accent, the chosen day filled, a dot on days with events.
import QtQuick
import qs.services.state
import qs.ui
import "../../../core/dates.js" as Dates
import "../../glyphs.js" as G

Rectangle {
    id: month

    property date value: new Date()
    property date shown: new Date(value.getFullYear(), value.getMonth(), 1)
    readonly property int first: Qt.locale().firstDayOfWeek % 7
    readonly property var days: {
        const start = new Date(shown.getFullYear(), shown.getMonth(), 1);
        const lead = (start.getDay() - first + 7) % 7;
        return Array.from({
            length: 42
        }, (_, i) => new Date(start.getFullYear(), start.getMonth(), 1 - lead + i));
    }

    signal picked(date day)

    implicitWidth: 236
    implicitHeight: column.implicitHeight + 16
    radius: 16
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    Column {
        id: column

        x: 8
        y: 8
        width: parent.width - 16
        spacing: 4

        Item {
            width: parent.width
            height: 28

            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 28
                dim: true
                glyph: G.chevronLeft
                label: qsTrId("calendar.miniMonth.previousMonth")
                onClicked: month.shown = new Date(month.shown.getFullYear(), month.shown.getMonth() - 1, 1)
            }
            Text {
                anchors.centerIn: parent
                text: Dates.monthTitle(month.shown)
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            CircleButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                diameter: 28
                dim: true
                glyph: G.chevronRight
                label: qsTrId("calendar.miniMonth.nextMonth")
                onClicked: month.shown = new Date(month.shown.getFullYear(), month.shown.getMonth() + 1, 1)
            }
        }
        Grid {
            width: parent.width
            columns: 7
            rowSpacing: 2

            Repeater {
                model: 7

                Text {
                    required property int index

                    width: column.width / 7
                    height: 22
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: Dates.dayLetter((index + month.first) % 7)
                    font.family: Theme.font
                    font.pointSize: Theme.pt(10.5)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
            Repeater {
                model: month.days

                MonthCell {
                    required property var modelData

                    day: modelData
                    value: month.value
                    shown: month.shown
                    width: column.width / 7
                    onPicked: d => month.picked(d)
                }
            }
        }
    }
}
