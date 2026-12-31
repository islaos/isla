pragma ComponentBehavior: Bound
// The rows of the event form: title, when, conflict line, all day, account and calendar, Meet, guests, place, reminder and repeat, description.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.form.guests
import qs.apps.calendar.compose.form.rows
import qs.services.state
import qs.ui
import "../../core/dates.js" as Dates
import "../draft/draft.js" as Draft
import "../glyphs.js" as G

// `form` is the EventForm: its state `f`, set(key, value), handleKey(event),
// the conflict `check`, and the popovers it opens.
Column {
    id: body

    required property var form
    readonly property var f: form.f
    readonly property var calendar: CalendarStore.revision >= 0 && f.calendarId ? CalendarStore.calendar(f.calendarId) : null
    property alias titleInput: title.input
    property alias startField: when.startField
    property alias pickerButton: picker
    property alias guestField: guests

    spacing: 8

    TitleRow {
        id: title

        width: body.width
        form: body.form
        dot: body.calendar ? body.calendar.color : Theme.accent
    }
    FormRow {
        width: body.width
        glyph: G.clock
        glyphTop: 6

        WhenRow {
            id: when

            width: parent.width
            form: body.form
        }
    }
    ConflictRow {
        width: body.width
        form: body.form
    }
    AllDayRow {
        width: body.width
        form: body.form
    }
    FormRow {
        width: body.width
        glyph: G.calAccount
        glyphTop: pickerLabel.height + 4 + (picker.height - 17) / 2

        Column {
            width: parent.width
            spacing: 4

            Text {
                id: pickerLabel

                text: qsTrId("calendar.formBody.accountAndCalendar")
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
            PickerButton {
                id: picker

                width: parent.width
                calendarId: body.f.calendarId
                onClicked: body.form.openPicker(picker)
            }
        }
    }
    MeetRow {
        width: body.width
        checked: body.f.meet
        existing: body.f.hadMeet ? body.f.meetUrl : ""
        onToggled: value => body.form.set("meet", value)
    }
    FormRow {
        width: body.width
        glyph: G.people
        glyphTop: 8

        GuestField {
            id: guests

            width: parent.width
            guests: body.f.guests
            accountId: body.calendar ? body.calendar.accountId : ""
            onChanged: list => body.form.set("guests", list)
            onKeyPressed: event => body.form.handleKey(event)
        }
    }
    FormRow {
        width: body.width

        Field {
            width: parent.width
            height: Math.max(34, input.contentHeight + 14)
            glyph: G.mapMarker
            placeholder: qsTrId("calendar.formBody.addLocation")
            text: body.f.location
            onEdited: body.form.set("location", text)
            onKeyPressed: event => body.form.handleKey(event)
        }
    }
    ReminderRow {
        width: body.width
        form: body.form
    }
    FormRow {
        width: body.width
        glyph: G.text
        glyphTop: 8

        NotesBox {
            width: parent.width
            text: body.f.description
            onEdited: value => body.form.set("description", value)
            onKeyPressed: event => body.form.handleKey(event)
        }
    }
}
