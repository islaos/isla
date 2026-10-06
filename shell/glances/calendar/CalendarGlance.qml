// The Calendário glance: the next event in the pill, its time in a bubble, the Agenda card, join and snooze actions.
import QtQuick
import qs.glances.kit
import qs.services.calendar
import "agenda.js" as Agenda

// Hidden until a calendar implementation fills the Calendar provider and
// something is ahead (gestures SPEC 2.2, 4.4).
GlanceDef {
    name: "calendar"
    label: "Calendário"
    glyph: String.fromCodePoint(0xF00F6)
    available: Calendar.ready && Calendar.next !== null
    row: Component {
        CalendarRow {}
    }
    mini: Component {
        CalendarMini {}
    }
    card: Component {
        CalendarCard {}
    }

    function menuHead(entry) {
        const e = Calendar.next;
        return e ? { glyph: glyph, text: "Próximo: ", bold: Agenda.hm(e.start), tail: " " + e.title } : { glyph: glyph, text: label };
    }

    function actions(entry) {
        const e = Calendar.next;
        const rows = [];
        if (e && Agenda.isMeet(e))
            rows.push({ label: Agenda.joinLabel(e), glyph: String.fromCodePoint(0xF0BDC), hint: "Meet", run: () => Calendar.join(e.id) });
        if (e)
            rows.push({ label: "Adiar lembrete", glyph: String.fromCodePoint(0xF068E), hint: "5 min", run: () => Calendar.snooze(e.id, 5) });
        rows.push({ label: "Abrir a agenda", glyph: String.fromCodePoint(0xF0E18), run: () => Calendar.openApp() });
        return rows;
    }
}
