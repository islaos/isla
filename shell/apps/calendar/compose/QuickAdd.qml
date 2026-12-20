pragma ComponentBehavior: Bound
// Quick add, the floating card under the day heads (520, radius 24): a sentence parsed live into chips, an overlap warning, More options and Add (Enter, or a shake when the day or time is missing).
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.quick
import qs.services.state
import qs.services.system
import "../core/dates.js" as Dates
import "quick/parse/quick-parse.js" as Parse
import "targets.js" as Targets
import "quick/quick-draft.js" as Draft

Rectangle {
    id: quick

    required property var view
    readonly property var writable: CalendarStore.revision >= 0 ? CalendarStore.calendars.filter(c => c.writable) : []
    readonly property var names: Parse.localeNames(Qt.locale())
    readonly property var parsed: Parse.parse(input.text, Clock.now, writable, names)
    // The picker writes view.draft.calendarId; it counts once it differs from what we offered.
    readonly property string pickedId: view.draft && view.draft.calendarId && view.draft.calendarId !== view.draft.offered ? view.draft.calendarId : ""
    property var meetChoice: null
    readonly property var calendar: (pickedId ? CalendarStore.calendar(pickedId) : null) || parsed.calendar || Targets.defaultCalendar(CalendarStore)
    readonly property bool calendarIsDefault: !pickedId && !parsed.calendar
    readonly property bool meet: meetChoice === null ? parsed.meet : meetChoice
    readonly property var range: Parse.range(parsed)
    readonly property var account: calendar ? CalendarStore.account(calendar.accountId) : null
    readonly property var check: range && !range.allDay ? Targets.conflict(CalendarStore, range.start, range.end, null) : null
    property bool saving: false

    implicitWidth: 520
    implicitHeight: body.implicitHeight + 24
    radius: 24
    color: Theme.overlay
    border.width: 1
    border.color: Theme.line
    transform: Translate {
        id: nudge
    }

    function setText(text) {
        input.text = text;
        input.cursorPosition = text.length;
    }
    function save() {
        if (!range || !calendar || saving) {
            shake.restart();
            return;
        }
        saving = true;
        CalendarStore.create(Draft.build(parsed, range, calendar, meet), (ok, result) => {
            quick.saving = false;
            if (ok)
                Targets.selectWhenReady(CalendarStore, quick.view, result.id);
        });
    }
    function more() {
        view.compose("form", Draft.more(parsed, range, calendar, meet));
    }
    function openPicker(anchor) {
        view.draft = {
            calendarId: calendar ? calendar.id : "",
            offered: calendar ? calendar.id : ""
        };
        view.openPopover("picker", anchor, "left");
    }

    Component.onCompleted: Qt.callLater(() => input.field.forceActiveFocus())

    Shake {
        id: shake

        target: nudge
    }

    Column {
        id: body

        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        SentenceBox {
            id: input

            width: parent.width
            onSubmit: quick.save()
            onMore: quick.more()
        }
        QuickHint {
            width: parent.width
            visible: input.text === ""
        }
        QuickChips {
            width: parent.width
            visible: input.text !== ""
            parsed: quick.parsed
            calendar: quick.calendar
            account: quick.account
            calendarIsDefault: quick.calendarIsDefault
            meet: quick.meet
            marks: true
            onMissing: input.field.forceActiveFocus()
            onPickCalendar: anchor => quick.openPicker(anchor)
            onToggleMeet: quick.meetChoice = !quick.meet
        }
        ConflictBox {
            width: parent.width
            visible: !!quick.check && quick.check.hit
            kind: "warn"
            text: quick.check ? quick.check.text : ""
            side: quick.check && quick.range ? Dates.hm(quick.range.start) + " to " + Dates.hm(quick.range.end) : ""
        }
        QuickFooter {
            width: parent.width
            ready: !!quick.range
            onMore: quick.more()
            onAdd: quick.save()
        }
    }

    Loader {
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "quick";
            item.screen = "";
            item.view = quick;
        }
    }
}
