// Dev IPC for the calendar scenes (isladevcalendar): world reset, fake helper requests, clock speed and calls into the registered calendar views.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.calendar
import qs.services.calendar
import qs.services.system

// `qs ipc call isladevcalendar <fn> ...` (ISLA_DEV=1; tools/calendar):
//   reset()                  CalendarStore.devReset(): fresh helper, default settings, live state cleared
//   request(cmd, json)       a fake helper request ({cmd, ...json}); answers "sent", reply() the answer
//   reply()                  the last request's answer as JSON
//   status()                 store, accounts, Calendar and meeting summary as JSON
//   speed(x)                 the island's time runs x times faster (the mock's 250 ms steps); 1 stops
//   find(title, day)         the id of the event `title` on the fixture's day `day` (0 = base)
//   call(name, fn, json)     calls fn(...args) on the registered item `name` ("view", or
//                            "name@DP-4"; ViewHook.qml), or sets the property fn to args[0]
//   act(fn, json)            Calendar.fn(...args) (the island contract's actions)
//   store(fn, json)          CalendarStore.fn(...args) (setConnected, setDefault, refresh, ...)
//   items()                  the registered items
// json is an array of arguments (request: one object); "@Title" or
// "@Title#day" becomes that event's id, "date:2026-10-09" or
// "date:2026-10-09T16:00" a Date, "ms:..." the same in ms, inside objects
// and arrays too.
Scope {
    id: dev

    property string lastReply: ""
    property real speedFactor: 1
    readonly property string base: Quickshell.env("ISLA_CALENDAR_BASE") || "2026-10-06"
    // The mock finds events by the start of their title ("Daily" for "Daily · Produto").
    function eventId(title: string, day: int): string {
        const d = new Date(base + "T00:00:00");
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

    function summary(): var {
        const m = Calendar.meeting;
        return {
            fake: CalendarStore.fake,
            status: CalendarStore.status,
            events: (CalendarStore.events || []).length,
            accounts: (CalendarStore.accounts || []).map(a => a.label + ":" + a.state + (a.connected ? "" : ":off")),
            ready: Calendar.ready,
            calendarStatus: Calendar.status,
            meeting: m ? (m.phase + " " + (m.event ? m.event.title : "")) : "",
            now: Qt.formatDateTime(Clock.now, "yyyy-MM-ddTHH:mm"),
            items: DevRegistry.names()
        };
    }

    Timer {
        interval: 250
        repeat: true
        running: dev.speedFactor > 1
        onTriggered: Clock.offset += 250 * (dev.speedFactor - 1)
    }

    IpcHandler {
        target: "isladevcalendar"

        function reset(): string {
            dev.speedFactor = 1;
            dev.lastReply = "";
            CalendarStore.devReset();
            return "ok";
        }
        function request(cmd: string, json: string): string {
            dev.lastReply = "";
            CalendarStore.devRequest(cmd, json && json.trim() ? dev.resolve(JSON.parse(json)) : {}, (ok, result) => {
                dev.lastReply = JSON.stringify({
                    ok: ok,
                    result: result
                });
            });
            return "sent";
        }
        function reply(): string {
            return dev.lastReply;
        }
        function status(): string {
            return JSON.stringify(dev.summary());
        }
        function speed(x: real): string {
            dev.speedFactor = Math.max(1, x);
            return "ok";
        }
        function find(title: string, day: int): string {
            return dev.eventId(title, day) || "none";
        }
        function call(name: string, fn: string, json: string): string {
            const [key, screen] = name.split("@");
            const item = DevRegistry.find(key, screen || "DP-2");
            if (!item)
                return "no " + name;
            const a = dev.args(json);
            if (typeof item[fn] === "function")
                return dev.answer(item[fn](...a));
            if (!(fn in item))
                return "no " + fn + " in " + name;
            item[fn] = a[0];
            return "ok";
        }
        function act(fn: string, json: string): string {
            if (typeof Calendar[fn] !== "function")
                return "no action " + fn;
            return dev.answer(Calendar[fn](...dev.args(json)));
        }
        function store(fn: string, json: string): string {
            if (typeof CalendarStore[fn] !== "function")
                return "no store function " + fn;
            return dev.answer(CalendarStore[fn](...dev.args(json)));
        }
        function items(): string {
            return DevRegistry.names().join(" ");
        }
    }
}
