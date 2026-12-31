// The Calendar glance: its row, bubble mini, agenda card and quick actions, shown whenever the calendar provider runs.
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.kit
import qs.glances.calendar.home
import qs.services.calendar
import "actions.js" as Actions
import "glance.js" as Glance

// calendar-final SPEC 5.1: available whenever Calendar.ready (the empty and
// signed-out glances show too). `alert` pulses its bubble from T-2 to T+3
// of a meeting with a link (BubbleAlarm reads it).
GlanceDef {
    readonly property bool alert: Calendar.ready && Glance.mini(Calendar, AgendaClock.now).alert === true

    name: "calendar" // i18n: not text
    label: qsTrId("glances.calendarGlance.calendar")
    glyph: CalGlyph.calToday
    available: Calendar.ready
    row: Component {
        CalendarRow {}
    }
    mini: Component {
        CalendarMini {}
    }
    card: Component {
        CalendarCard {}
    }
    sizes: ["S", "Wide", "Large"] // i18n: not text
    widget: Component {
        CalendarWidget {}
    }

    function menuHead(entry) {
        return Actions.head(Calendar, CalGlyph, AgendaClock.now);
    }

    function actions(entry) {
        return Actions.rows(Calendar, CalGlyph, AgendaClock.now);
    }

    // The hub tile: the event the mini counts down to or runs, or the
    // glance's own line for a free day ("Nothing today", "Free the rest of
    // the day"), "Connect account" signed out, "syncing…" while loading.
    function hubText(entry) {
        const m = Glance.glance(Calendar, AgendaClock.now);
        return m.mode === "signedOut" ? m.when : m.mode === "loading" ? m.rest : m.title;
    }
}
