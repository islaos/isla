pragma ComponentBehavior: Bound
// The rows of the event form: title, when, conflict line, all day, account and calendar, Meet, guests, place, reminder and repeat, description.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.form.guests
import qs.services.state
import qs.ui
import "../../core/dates.js" as Dates
import "../draft.js" as Draft
import "../glyphs.js" as G

// `form` is the EventForm: its state `f`, set(key, value), handleKey(event),
// the conflict `check`, and the popovers it opens.
Column {
    id: body

    required property var form
    readonly property var f: form.f
    readonly property var calendar: CalendarStore.revision >= 0 && f.calendarId ? CalendarStore.calendar(f.calendarId) : null
    property alias titleInput: title
    property alias startField: when.startField
    property alias pickerButton: picker
    property alias guestField: guests

    spacing: 8

    FormRow {
        width: body.width
        height: Math.max(40, title.contentHeight + 12)
        dot: body.calendar ? body.calendar.color : Theme.accent

        TextInput {
            id: title

            width: parent.width
            height: parent.height
            verticalAlignment: TextInput.AlignVCenter
            text: body.f.title
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(18)
            font.weight: Font.Bold
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            Accessible.name: "Title"
            onTextEdited: body.form.set("title", text)
            Keys.onPressed: event => body.form.handleKey(event)

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: title.text === ""
                text: "Add title"
                font: title.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1.5
                color: title.activeFocus ? Theme.accent : Theme.fillHover
            }
        }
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
    FormRow {
        width: body.width
        visible: !body.f.allDay
        height: Math.max(22, check.implicitHeight)

        Row {
            id: check

            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: body.form.check.hit ? G.calAlert : G.checkCircle
                size: 13
                color: body.form.check.hit ? Theme.danger : Theme.success
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: body.form.check.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: body.form.check.hit ? Theme.danger : Theme.success
                renderType: Theme.textRendering
            }
        }
    }
    FormRow {
        width: body.width
        height: Math.max(30, allDayLabel.implicitHeight + 8)

        Text {
            id: allDayLabel

            anchors.verticalCenter: parent.verticalCenter
            text: "All day"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            anchors.right: allDay.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: body.f.allDay ? "" : Dates.dur(Draft.minOf(body.f.end) - Draft.minOf(body.f.start))
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Switch {
            id: allDay

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: body.f.allDay
            label: "All day"
            onToggled: value => body.form.set("allDay", value)
        }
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

                text: "Account and calendar"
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
            placeholder: "Add location"
            text: body.f.location
            onEdited: body.form.set("location", text)
            onKeyPressed: event => body.form.handleKey(event)
        }
    }
    FormRow {
        width: body.width

        // Side by side, or one under the other when large text does not fit.
        Grid {
            width: parent.width
            columns: reminderChip.implicitWidth + 6 + repeatChip.implicitWidth <= width ? 2 : 1
            spacing: 6

            Chip {
                id: reminderChip

                size: 30
                pad: 10
                glyph: G.bell
                tail: G.chevronDown
                text: Draft.reminderLabel(body.f.reminder)
                onClicked: body.form.openMenu("reminder", reminderChip)
            }
            Chip {
                id: repeatChip

                size: 30
                pad: 10
                glyph: G.repeat
                tail: G.chevronDown
                text: Draft.recurText(body.f)
                onClicked: body.form.openMenu("repeat", repeatChip)
            }
        }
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
