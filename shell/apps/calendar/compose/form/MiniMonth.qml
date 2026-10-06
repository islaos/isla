pragma ComponentBehavior: Bound
// The form's date popover: a 236 px month (locale week start) with today in accent, the chosen day filled, a dot on days with events.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import qs.ui
import "../../core/dates.js" as Dates
import "../glyphs.js" as G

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
                label: "Previous month"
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
                label: "Next month"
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
                    text: Qt.locale().dayName((index + month.first) % 7, Locale.NarrowFormat)
                    font.family: Theme.font
                    font.pointSize: Theme.pt(10.5)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
            Repeater {
                model: month.days

                Rectangle {
                    id: cell

                    required property var modelData
                    readonly property bool on: Dates.sameDay(modelData, month.value)
                    readonly property bool today: Dates.sameDay(modelData, Clock.now)
                    readonly property bool busy: CalendarStore.revision >= 0 && CalendarStore.eventsOn(modelData).length > 0

                    width: column.width / 7
                    height: 30
                    radius: 10
                    color: on ? Theme.accent : mouse.containsMouse ? Theme.fillHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.getDate()
                        font.family: Theme.font
                        font.pointSize: Theme.pt(12.5)
                        font.weight: cell.on || cell.today ? Font.Bold : Font.Normal
                        font.features: {
                            "tnum": 1
                        }
                        color: cell.on ? Theme.inkOnAccent : cell.today ? Theme.accent : cell.modelData.getMonth() !== month.shown.getMonth() ? Theme.inkFaint : Theme.ink
                        renderType: Theme.textRendering
                    }
                    Rectangle {
                        visible: cell.busy && !cell.on
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        width: 3
                        height: 3
                        radius: 1.5
                        color: Theme.inkFaint
                    }
                    MouseArea {
                        id: mouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: month.picked(cell.modelData)
                    }
                }
            }
        }
    }
}
