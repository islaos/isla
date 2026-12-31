// The event form's menu rows: the 15 min time list, the reminder choices and the repeat choices, each row with its action on `form`.
.pragma library
.import "../../core/dates.js" as Dates
.import "../draft/draft.js" as Draft
.import "../draft/repeat.js" as Repeat
.import "../glyphs.js" as G

// 15 min steps: from 06:00 for the start, after the start (with the length) for the end.
function timeRows(form, which) {
    const f = form.f;
    const rows = [];
    const from = Draft.minOf(f.start);
    const first = which === "start" ? 6 * 60 : from + 15;
    const last = which === "start" ? 23 * 60 + 45 : Math.min(from + 8 * 60, 24 * 60 - 15);
    const value = Draft.minOf(which === "start" ? f.start : f.end);
    for (let m = first; m <= last; m += 15) {
        const hm = Draft.hmOf(m);
        rows.push({
            text: Draft.fmt(hm),
            glyph: G.clock,
            hint: which === "start" ? "" : Dates.dur(m - from),
            checked: m === value,
            action: () => (which === "start" ? form.setStart(hm) : form.set("end", hm)),
        });
    }
    return rows;
}
function reminderRows(form) {
    const f = form.f;
    return [-1, 5, 10, 30, 60, 1440].map((m) => ({
        text: Repeat.reminderLabel(m),
        glyph: m < 0 ? G.bellOff : G.bell,
        checked: f.reminder === m,
        action: () => form.set("reminder", m),
    }));
}
function repeatRows(form) {
    const f = form.f;
    const kinds = ["none", "weekdays", "weekly"].concat(
        f.recurRules.length && Repeat.recurKind(f.recurRules) === "custom" ? ["custom"] : []
    );
    return kinds.map((k) => ({
        text:
            Repeat.recurText(
                Object.assign({}, f, {
                    recur: k,
                })
            ) + (k === "weekdays" ? qsTrId("calendar.formRows.monToFri") : ""),
        glyph: G.repeat,
        checked: f.recur === k,
        action: () => form.set("recur", k),
    }));
}
