pragma ComponentBehavior: Bound

// Month mode: a 6 x 7 grid from the locale's first weekday under a weekday row; arrows move a day cursor, Enter opens that day in the agenda.
import QtQuick
import qs.services.state
import "../calendar-days.js" as Days

Item {
    id: month

    required property var view

    readonly property var cells: Days.monthGrid(view.day)
    readonly property real cellWidth: (width + 2) / 7
    readonly property real cellHeight: (height - 24 + 2) / 6

    // Arrows move the day cursor (a ring from the first key on); Enter opens the day.
    function handleKey(event) {
        const steps = {};
        steps[Qt.Key_Left] = -1;
        steps[Qt.Key_Right] = 1;
        steps[Qt.Key_Up] = -7;
        steps[Qt.Key_Down] = 7;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            view.openDay(view.monthCursor);
            return true;
        }
        const step = steps[event.key];
        if (step === undefined)
            return false;
        const next = Days.addDays(view.monthCursor, step);
        view.monthCursor = next;
        view.monthKeyed = true;
        if (next.getMonth() !== view.day.getMonth()) {
            view.day = Days.monthStart(next);
            view.monthCursor = next;
        }
        return true;
    }

    Row {
        id: weekdays

        height: 24

        Repeater {
            model: Days.weekdays().map(i => Days.dayName(i))

            Text {
                required property string modelData

                width: month.cellWidth
                height: 24
                leftPadding: 10
                verticalAlignment: Text.AlignVCenter
                text: modelData
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    Repeater {
        model: month.cells

        MonthCell {
            required property var modelData
            required property int index

            x: (index % 7) * month.cellWidth
            y: 24 + Math.floor(index / 7) * month.cellHeight
            width: month.cellWidth - 2
            height: month.cellHeight - 2
            view: month.view
            day: modelData
            outside: modelData.getMonth() !== month.view.day.getMonth()
            cursor: month.view.monthKeyed && Days.sameDay(modelData, month.view.monthCursor)
        }
    }
}
