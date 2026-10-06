// Dev IPC for the calendar's data (isladevcaldump): the store, the island provider and the live meeting as JSON, and the provider's actions.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.calendar
import qs.services.calendar
import qs.services.system
import "../../apps/calendar/core/dates.js" as Dates

// `qs ipc call isladevcaldump <fn> ...` (ISLA_DEV=1):
//   dump()               store and provider summary (accounts, calendars,
//                        today's events, Calendar.today/tomorrow/next,
//                        status, notice, multiAccount, meeting)
//   meeting()            the live meeting in one line
//   call(name, a, b)     Calendar.<name>(a, b) ("" arguments dropped)
//   request(cmd, json)   a raw fake-helper request (fakeOffline, fakeInvite,
//                        ...), CalendarStore.devRequest; prints the reply
Scope {
    id: dev

    function brief(e) {
        return e ? Dates.hm(e.start) + " " + e.title : null;
    }

    function clockOf(ms) {
        return ms ? Qt.formatDateTime(new Date(ms), "HH:mm:ss") : "";
    }

    function meetingLine() {
        const m = Calendar.meeting;
        if (!m)
            return "none";
        const bits = [m.phase, brief(m.event)];
        if (m.options)
            bits.push("options: " + m.options.map(brief).join(" | "));
        if (m.joinedAt)
            bits.push("joinedAt " + clockOf(m.joinedAt));
        if (m.endedAt)
            bits.push("endedAt " + clockOf(m.endedAt));
        if (m.switchTo)
            bits.push("switchTo " + brief(m.switchTo.event) + " at " + clockOf(m.switchTo.at));
        return bits.join(" · ");
    }

    IpcHandler {
        target: "isladevcaldump"

        function dump(): string {
            const s = CalendarStore;
            return JSON.stringify({
                available: s.available,
                fake: s.fake,
                status: s.status,
                accounts: s.accounts.map(a => [a.label, a.email, a.state, a.connected ? "on" : "off", a.isDefault ? "default" : ""].join(" ")),
                calendars: s.calendars.map(c => c.name + " " + c.color + (c.visible ? "" : " hidden")),
                events: s.events.length,
                todayStore: s.eventsOn(new Date(Clock.ms())).map(dev.brief),
                calendarReady: Calendar.ready,
                today: Calendar.today.map(dev.brief),
                tomorrow: Calendar.tomorrow.map(dev.brief),
                next: dev.brief(Calendar.next),
                calendarStatus: Calendar.status,
                notice: Calendar.notice,
                multiAccount: Calendar.multiAccount,
                meeting: dev.meetingLine()
            }, null, 1);
        }

        function meeting(): string {
            return dev.meetingLine();
        }

        function request(cmd: string, json: string): string {
            CalendarStore.devRequest(cmd, json ? JSON.parse(json) : {}, (ok, r) => console.log("isladevcaldump", cmd, ok, JSON.stringify(r)));
            return "sent";
        }

        function call(name: string, a: string, b: string): string {
            const args = [a, b].filter(x => x !== "").map(x => /^\d+$/.test(x) ? Number(x) : x);
            Calendar[name](...args);
            return dev.meetingLine();
        }
    }
}
