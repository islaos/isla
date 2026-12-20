pragma ComponentBehavior: Bound
// The event form's popovers: the mini month, the 15 min time list (lengths for the end), the reminder and the repeat menus.
import QtQuick
import qs.apps.calendar.compose.kit
import "../../core/dates.js" as Dates
import "../draft/draft.js" as Draft
import "../draft/repeat.js" as Repeat
import "../glyphs.js" as G

Item {
    id: menus

    required property var form
    readonly property var f: form.f
    property alias datePop: datePop
    property alias timePop: timePop
    property alias reminderPop: reminderPop
    property alias repeatPop: repeatPop

    Connections {
        target: menus.form.view

        function onDraftChanged() {
            const d = menus.form.view.draft;
            if (d && d.calendarId && d.calendarId !== menus.form.f.calendarId)
                menus.form.set("calendarId", d.calendarId);
        }
    }

    // 15 min steps: from 06:00 for the start, after the start (with the length) for the end.
    function timeRows(which) {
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
                action: () => which === "start" ? menus.form.setStart(hm) : menus.form.set("end", hm)
            });
        }
        return rows;
    }
    function reminderRows() {
        return [-1, 5, 10, 30, 60, 1440].map(m => ({
                    text: Repeat.reminderLabel(m),
                    glyph: m < 0 ? G.bellOff : G.bell,
                    checked: f.reminder === m,
                    action: () => menus.form.set("reminder", m)
                }));
    }
    function repeatRows() {
        const kinds = ["none", "weekdays", "weekly"].concat(f.recurRules.length && Repeat.recurKind(f.recurRules) === "custom" ? ["custom"] : []);
        return kinds.map(k => ({
                    text: Repeat.recurText(Object.assign({}, f, {
                        recur: k
                    })) + (k === "weekdays" ? " (Mon to Fri)" : ""),
                    glyph: G.repeat,
                    checked: f.recur === k,
                    action: () => menus.form.set("recur", k)
                }));
    }
    // Keys of the time field while its list is open (the field keeps the
    // keyboard): Up, Down and Return move and pick, Esc closes only the list.
    function timeKey(event) {
        if (!timePop.shown)
            return false;
        if (event.key === Qt.Key_Escape) {
            timePop.close();
            return true;
        }
        return timeMenu.handleKey(event);
    }
    // A real edit in the time field drops the lit row, so Return commits the typed time.
    function timeEdited() {
        timeMenu.current = -1;
    }

    PanePopover {
        id: datePop

        view: menus.form.view
        name: "date"

        MiniMonth {
            value: menus.f.day
            onPicked: day => {
                menus.form.set("day", Dates.dayStart(day));
                datePop.close();
            }
        }
    }
    PanePopover {
        id: timePop

        view: menus.form.view
        name: "time"
        grabsFocus: false

        PickMenu {
            id: timeMenu

            implicitWidth: 160
            maxHeight: 232
            rows: timePop.shown ? menus.timeRows(menus.form.timeFor) : []
            onDone: {
                timePop.close();
                const field = timePop.anchor as TimeField;
                if (field)
                    field.settle();
            }
        }
    }
    PanePopover {
        id: reminderPop

        view: menus.form.view
        name: "reminder"

        PickMenu {
            rows: reminderPop.shown ? menus.reminderRows() : []
            onDone: reminderPop.close()
        }
    }
    PanePopover {
        id: repeatPop

        view: menus.form.view
        name: "repeat"

        PickMenu {
            rows: repeatPop.shown ? menus.repeatRows() : []
            onDone: repeatPop.close()
        }
    }
}
