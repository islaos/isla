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
    readonly property SceneArgs scene: SceneArgs {}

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
            CalendarStore.devRequest(cmd, json && json.trim() ? dev.scene.resolve(JSON.parse(json)) : {}, (ok, result) => {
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
            return dev.scene.eventId(title, day) || "none";
        }
        function call(name: string, fn: string, json: string): string {
            const [key, screen] = name.split("@");
            const item = DevRegistry.find(key, screen || "DP-2");
            if (!item)
                return "no " + name;
            const a = dev.scene.args(json);
            if (typeof item[fn] === "function")
                return dev.scene.answer(item[fn](...a));
            if (!(fn in item))
                return "no " + fn + " in " + name;
            item[fn] = a[0];
            return "ok";
        }
        function act(fn: string, json: string): string {
            if (typeof Calendar[fn] !== "function")
                return "no action " + fn;
            return dev.scene.answer(Calendar[fn](...dev.scene.args(json)));
        }
        function store(fn: string, json: string): string {
            if (typeof CalendarStore[fn] !== "function")
                return "no store function " + fn;
            return dev.scene.answer(CalendarStore[fn](...dev.scene.args(json)));
        }
        function items(): string {
            return DevRegistry.names().join(" ");
        }
    }
}
