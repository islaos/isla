pragma ComponentBehavior: Bound
// Quick add in the app's right pane: a sentence parsed live into chips, the conflict line, the day it lands on, More options and Save (Enter, or a shake when the day or time is missing).
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.quick
import qs.services.state
import qs.services.system
import "../core/dates.js" as Dates
import "quick-parse.js" as Parse
import "targets.js" as Targets
import "glyphs.js" as G

Item {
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

    function setText(text) {
        input.text = text;
        input.cursorPosition = text.length;
    }
    function draft() {
        return {
            title: parsed.title || "New event",
            start: range.start,
            end: range.end,
            allDay: range.allDay,
            calendarId: calendar ? calendar.id : "",
            location: "",
            description: "",
            meet: meet,
            guests: [],
            reminder: range.allDay ? -1 : null,
            recurrence: [],
            notify: false
        };
    }
    function save() {
        if (!range || !calendar || saving) {
            shake.restart();
            return;
        }
        saving = true;
        CalendarStore.create(draft(), (ok, result) => {
            quick.saving = false;
            if (ok)
                Targets.selectWhenReady(CalendarStore, quick.view, result.id);
        });
    }
    function more() {
        const d = {
            title: parsed.title,
            allDay: parsed.allDay,
            calendarId: calendar ? calendar.id : "",
            meet: meet
        };
        if (parsed.day)
            d.day = parsed.day;
        if (range && !range.allDay) {
            d.start = range.start;
            d.end = range.end;
        }
        view.compose("form", d);
    }
    function openPicker(anchor) {
        view.draft = {
            calendarId: calendar ? calendar.id : "",
            offered: calendar ? calendar.id : ""
        };
        view.openPopover("picker", anchor, "left");
    }

    Component.onCompleted: Qt.callLater(() => input.field.forceActiveFocus())

    Item {
        id: frame

        x: 14
        y: 4
        width: parent.width - 28
        height: parent.height - 18
        transform: Translate {
            id: nudge
        }

        SequentialAnimation {
            id: shake

            NumberAnimation {
                target: nudge
                property: "x"
                to: Theme.reducedMotion ? 0 : -4
                duration: 80
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: nudge
                property: "x"
                to: Theme.reducedMotion ? 0 : 4
                duration: 160
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: nudge
                property: "x"
                to: 0
                duration: 80
                easing.type: Easing.InOutSine
            }
        }

        Column {
            width: parent.width
            spacing: 10

            PaneHead {
                width: parent.width
                title: "New event"
                glyph: G.calPlus
                onClose: quick.view.closePane()
            }
            SentenceBox {
                id: input

                width: parent.width
                onSubmit: quick.save()
            }
            Column {
                width: parent.width
                spacing: 8

                Text {
                    width: parent.width
                    text: quick.parsed.title || "No title yet"
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(16)
                    font.weight: quick.parsed.title ? Font.Bold : Font.Normal
                    color: quick.parsed.title ? Theme.ink : Theme.inkFaint
                    renderType: Theme.textRendering
                }
                QuickChips {
                    width: parent.width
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
            }
            ConflictBox {
                width: parent.width
                kind: quick.check ? (quick.check.hit ? "warn" : "ok") : "idle"
                text: quick.check ? quick.check.text : quick.range ? "All day, takes no time" : "Say a day and a time to check conflicts"
                side: quick.check ? Dates.hm(quick.range.start) + " to " + Dates.hm(quick.range.end) : ""
            }
            DayPreview {
                width: parent.width
                range: quick.range
                title: quick.parsed.title
                draftColor: quick.calendar ? quick.calendar.color : Theme.accent
                draftMark: quick.account ? quick.account.glyph : ""
            }
            Text {
                width: parent.width
                text: "A day, a time, \"for 30 min\" and <b>#calendar</b> become fields; \"with meet\" adds a video call. The rest is the title."
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                lineHeight: 17
                lineHeightMode: Text.FixedHeight
                color: Theme.inkFaint
                linkColor: Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 38

            PillButton {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                ghost: true
                glyph: G.tune
                text: "More options"
                onClicked: quick.more()
            }
            PillButton {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                accent: true
                text: "Save"
                keyHint: "Enter"
                opacity: quick.range ? 1 : 0.45
                onClicked: quick.save()
            }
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
