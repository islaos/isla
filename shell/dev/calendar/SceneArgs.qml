// The calendar scenes' argument helpers: event titles, dates and JSON arguments resolved as isladevcalendar takes them, and answers as strings.
import QtQuick
import Quickshell
import qs.apps.calendar

QtObject {
    id: scene

    readonly property string base: Quickshell.env("ISLA_CALENDAR_BASE") || "2026-10-06"
    // The mock finds events by the start of their title ("Daily" for "Daily · Produto").
    function eventId(title: string, day: int): string {
        const d = new Date(scene.base + "T00:00:00");
        d.setDate(d.getDate() + day);
        const that = (CalendarStore.events || []).filter(e => e.start.toDateString() === d.toDateString());
        const hit = that.find(e => e.title === title) || that.find(e => e.title.startsWith(title));
        return hit ? hit.id : "";
    }

    function stamp(text: string): var {
        return new Date(text.length > 10 ? text : text + "T00:00:00");
    }

    function resolve(v): var {
        if (typeof v === "string" && v.startsWith("@")) {
            const m = v.slice(1).match(/^(.*?)(?:#(-?\d+))?$/);
            return eventId(m[1], m[2] ? parseInt(m[2]) : 0) || v;
        }
        if (typeof v === "string" && v.startsWith("date:"))
            return stamp(v.slice(5));
        if (typeof v === "string" && v.startsWith("ms:"))
            return stamp(v.slice(3)).getTime();
        if (Array.isArray(v))
            return v.map(x => resolve(x));
        if (v && typeof v === "object") {
            const out = {};
            for (const k in v)
                out[k] = resolve(v[k]);
            return out;
        }
        return v;
    }

    // The scripts send JSON with a leading space: Quickshell's CLI reads a
    // bare "[...]" argument as a list.
    function args(json: string): var {
        if (!json || !json.trim())
            return [];
        const v = JSON.parse(json);
        return resolve(Array.isArray(v) ? v : [v]);
    }

    function answer(v): string {
        if (v === undefined || v === null)
            return "ok";
        return typeof v === "object" ? JSON.stringify(v) : String(v);
    }
}
