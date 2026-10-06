pragma ComponentBehavior: Bound

// Today's all-day events as chips under the Agenda card's header, the calendar's glyph in its colour; a click opens the event.
import QtQuick
import qs.glances.calendar.widgets
import qs.services.calendar

// Wrapping, gap 6, padding 0 2.
Flow {
    id: chips

    property var events: []

    spacing: 6
    leftPadding: 2
    rightPadding: 2

    Repeater {
        model: chips.events

        delegate: Chip {
            required property var modelData

            text: modelData.title
            glyph: modelData.calendarGlyph || CalGlyph.calBlank
            glyphColor: modelData.color
            onClicked: Calendar.openEvent(modelData.id)
        }
    }
}
