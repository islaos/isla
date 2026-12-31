// Quick add's parsed chips (26 px): day, time and length, account and calendar, Google Meet; a missing one is dashed and clickable.
import QtQuick
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.kit.chip
import qs.services.system
import "../../core/dates.js" as Dates
import "../glyphs.js" as G

Flow {
    id: chips

    // The parse (quick-parse.js) and the calendar it lands on.
    property var parsed: null
    property var calendar: null
    property var account: null
    property bool calendarIsDefault: true
    property bool meet: false
    property bool marks: false

    signal missing
    signal pickCalendar(Item anchor)
    signal toggleMeet

    function dayText(day) {
        const label = Dates.dayLabel(day, Clock.now);
        return label !== Dates.dateLong(day) ? label + ", " + Dates.dateShort(day) : label;
    }

    spacing: 6

    Chip {
        size: 26
        glyph: G.calBlank
        dashed: !chips.parsed || !chips.parsed.day
        text: chips.parsed && chips.parsed.day ? chips.dayText(chips.parsed.day) : qsTrId("calendar.quickChips.day")
        clickable: dashed
        onClicked: chips.missing()
    }
    Chip {
        size: 26
        glyph: G.clock
        numeric: true
        dashed: !chips.parsed || (!chips.parsed.allDay && !chips.parsed.start)
        text: !chips.parsed ? qsTrId("calendar.quickChips.time") : chips.parsed.allDay ? qsTrId("calendar.quickChips.allDay") : chips.parsed.start ? Dates.hm(new Date(2000, 0, 1, chips.parsed.start[0], chips.parsed.start[1])) + " · " + Dates.dur(chips.parsed.min) : qsTrId("calendar.quickChips.time")
        clickable: dashed
        onClicked: chips.missing()
    }
    Chip {
        id: calChip

        size: 26
        visible: chips.calendar !== null
        dot: chips.calendar ? chips.calendar.color : "transparent"
        text: chips.calendar ? chips.calendar.name : ""
        mark: chips.marks && chips.account ? chips.account.glyph : ""
        tag: chips.calendarIsDefault ? qsTrId("calendar.quickChips.default") : ""
        onClicked: chips.pickCalendar(calChip)
    }
    Chip {
        size: 26
        glyph: G.videoOutline
        text: "Google Meet" // i18n: not text
        tint: chips.meet
        dashed: !chips.meet
        onClicked: chips.toggleMeet()
    }
}
