pragma ComponentBehavior: Bound
// Quick add's day preview: the day the draft lands on, up to 5 rows of 28 with the draft slotted among that day's events (both accounts).
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import "../../core/dates.js" as Dates

Column {
    id: preview

    // { start, end, allDay } of the draft, or null (nothing shown).
    property var range: null
    property string title
    property color draftColor: Theme.accent
    property string draftMark
    readonly property var rows: range && CalendarStore.revision >= 0 ? build() : []
    readonly property string label: range ? Dates.dayLabel(range.start, Clock.now) : ""

    // All day ones first (two at most), then up to five rows around the draft.
    function build() {
        const r = range;
        const evs = CalendarStore.eventsOn(r.start);
        const allDay = evs.filter(x => x.allDay).slice(0, 2).map(x => row(x, "day", "all day", false));
        if (r.allDay)
            return allDay.concat([draftRow("day", "all day")]);
        const items = evs.filter(x => !x.allDay).map(x => row(x, Dates.hm(x.start), Dates.dur((x.end - x.start) / 60000), x.start < r.end && x.end > r.start));
        items.push(draftRow(Dates.hm(r.start), Dates.dur((r.end - r.start) / 60000)));
        items.sort((a, b) => a.t - b.t || (a.draft ? 1 : -1));
        const at = Math.max(0, items.findIndex(x => x.draft));
        const from = Math.max(0, Math.min(at - 2, items.length - 5));
        return allDay.concat(items.slice(from, from + 5).slice(0, 5 - allDay.length));
    }
    function row(x, time, meta, hit) {
        return {
            t: x.start.getTime(),
            time: time,
            color: x.color,
            title: x.title,
            mark: CalendarStore.connected.length > 1 ? x.accountGlyph : "",
            meta: meta,
            hit: hit,
            draft: false
        };
    }
    function draftRow(time, meta) {
        return {
            t: range.start.getTime(),
            time: time,
            color: draftColor,
            title: title || "New event",
            mark: draftMark,
            meta: meta,
            hit: false,
            draft: true
        };
    }

    spacing: 2
    visible: range !== null

    Row {
        leftPadding: 4
        bottomPadding: 4
        spacing: 6

        Text {
            text: preview.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        Text {
            visible: preview.range !== null && preview.label.indexOf(",") < 0
            text: preview.range ? Dates.dateLong(preview.range.start).split(", ")[1] : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Repeater {
        model: preview.rows

        DayRow {
            required property var modelData

            width: preview.width
            time: modelData.time
            barColor: modelData.color
            title: modelData.title
            mark: modelData.mark
            meta: modelData.meta
            hit: modelData.hit
            draft: modelData.draft
        }
    }
}
