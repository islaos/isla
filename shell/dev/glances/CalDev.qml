// Dev IPC for the calendar glances: the mock agenda (isladevcal fill, clear).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.calendar

Scope {
    id: dev

    // Minutes from now (the mock's 13:42), or [days ahead, "hh:mm"].
    function at(when) {
        if (typeof when === "number")
            return new Date(Date.now() + when * 60000);
        const d = new Date();
        d.setDate(d.getDate() + when[0]);
        d.setHours(parseInt(when[1].slice(0, 2)), parseInt(when[1].slice(3)), 0, 0);
        return d;
    }

    function event(id, span, title, where, color, meet) {
        return {
            id: id,
            title: title,
            start: dev.at(span[0]),
            end: dev.at(span[1]),
            allDay: false,
            calendar: "Trabalho",
            color: color,
            location: meet ? "" : where,
            meetUrl: meet ? "https://meet.google.com/xkp-qwrt-tyu" : "",
            meetCode: meet ? "xkp-qwrt-tyu" : "",
            account: "Trabalho",
            organizer: {
                name: "Carla",
                avatar: ""
            },
            attendees: [],
            response: "accepted"
        };
    }

    // Calendar actions in the sandbox: they only log.
    QtObject {
        id: fakeBackend

        function join(id) {
            console.info("isladevcal: join " + id);
        }
        function snooze(id, minutes) {
            console.info("isladevcal: snooze " + id + " " + minutes);
        }
        function decline(id) {
            console.info("isladevcal: decline " + id);
        }
        function dismiss(id) {
            console.info("isladevcal: dismiss " + id);
        }
        function choose(id) {
            console.info("isladevcal: choose " + id);
        }
        function openApp() {
            console.info("isladevcal: openApp");
        }
        function openEvent(id) {
            console.info("isladevcal: openEvent " + id);
        }
    }

    IpcHandler {
        target: "isladevcal"

        function fill(): string {
            Calendar.backend = fakeBackend;
            Calendar.today = [dev.event("rev", [-252, -222], "Revis\u00e3o de design", "Sala 2", "#c08ef0", false), dev.event("daily", [18, 33], "Daily do squad", "", "#5fb4f0", true), dev.event("ana", [168, 198], "1:1 com Ana", "Sala 4", "#5fb4f0", false), dev.event("pilates", [258, 303], "Pilates", "Est\u00fadio Leve", "#5ccf8f", false)];
            Calendar.tomorrow = [dev.event("ciclo", [[1, "10:00"], [1, "11:00"]], "Planejamento do ciclo", "", "#5fb4f0", true), dev.event("jantar", [[1, "19:30"], [1, "21:00"]], "Jantar com a Elisa", "Centro", "#f6a04d", false)];
            Calendar.ready = true;
            return "ok";
        }
        function clear(): string {
            Calendar.ready = false;
            Calendar.today = [];
            Calendar.tomorrow = [];
            Calendar.meeting = null;
            return "ok";
        }
    }
}
