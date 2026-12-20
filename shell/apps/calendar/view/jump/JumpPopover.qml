// The "Go to" popover (288, overlay surface, radius 16): mini month, a date field with a live preview, Today and key hints.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.services.state
import qs.services.system
import qs.ui
import "jump-parse.js" as Parse
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Rectangle {
    id: popover

    required property var view

    property date shown: Days.monthStart(view.day)
    readonly property var target: Parse.parse(view.jumpQuery, Clock.now)
    readonly property int targetCount: target ? CalendarStore.eventsOn(target.date).length : 0

    function go(date) {
        view.jump(date);
    }

    // Keys while it is open: T goes to today when the field is not focused.
    function handleKey(event) {
        if (event.key === Qt.Key_T && !field.input.activeFocus) {
            go(Clock.now);
            return true;
        }
        return false;
    }

    implicitWidth: 288
    implicitHeight: column.implicitHeight + 22
    radius: 16
    color: Theme.overlay
    border.width: 1
    border.color: Theme.border

    onTargetChanged: {
        if (target && (target.date.getMonth() !== shown.getMonth() || target.date.getFullYear() !== shown.getFullYear()))
            shown = Days.monthStart(target.date);
    }
    Component.onCompleted: field.input.forceActiveFocus()

    Column {
        id: column

        x: 12
        y: 10
        width: parent.width - 24
        spacing: 8

        JumpHeader {
            host: popover
        }

        MiniMonth {
            width: parent.width
            month: popover.shown
            viewDay: popover.view.day
            target: popover.target ? popover.target.date : null
            onPicked: day => popover.go(day)
        }

        JumpField {
            id: field

            host: popover
        }

        JumpPreview {
            width: parent.width
            query: popover.view.jumpQuery
            target: popover.target
            count: popover.targetCount
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.line
        }

        JumpFooter {
            host: popover
        }
    }
}
