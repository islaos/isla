pragma Singleton
pragma ComponentBehavior: Bound

// The calendar's banners (calendar-final SPEC 6.4): popup reminders for events without a call link, and new invites with Yes / Maybe / No.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.calendar
import qs.services.state
import qs.services.system
import "notices.js" as Notices
import "../core/dates.js" as Dates

// Both go through notify-send to the island's own NotificationCenter, so
// they are real banners (glance, ear, Pendentes, history, Do Not Disturb).
// Reminders fire as the island's clock (Clock.ms(), dev clock included)
// crosses start - minutes, for visible events without a Meet link that I
// have not declined (meetings get the live activity instead); one Timer is
// armed for the next one. "Snooze 10 min" fires it again 10 min later.
Singleton {
    id: root

    // The clock time the last check covered, the reminders fired (by
    // event, minutes and start) and the snoozed ones ({ id, at }).
    property real covered: Clock.ms()
    property var fired: ({})
    property var snoozed: []
    readonly property string iconDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/calendar-icons"

    function start() {
        check();
    }

    function due(e) {
        return !e.meetUrl && e.response !== "declined" && e.reminders.length > 0;
    }

    // Fires the reminders due in (covered, now]; returns the next time one
    // is due (0 for none).
    function fireDue(now) {
        const soon = CalendarStore.eventsBetween(new Date(covered), new Date(now + 2 * 86400000)).filter(due);
        let next = 0;
        for (const e of soon)
            for (const f of Notices.fireTimes(e)) {
                if (f.at > covered && f.at <= now && !fired[f.key]) {
                    fired[f.key] = true;
                    remind(e);
                } else if (f.at > now && (!next || f.at < next)) {
                    next = f.at;
                }
            }
        return next;
    }

    // Fires the snoozed reminders due by `now`; returns the next one's time.
    function fireSnoozed(now) {
        for (const s of snoozed.filter(s => s.at <= now)) {
            const e = CalendarStore.find(s.id);
            if (e && s.at > covered)
                remind(e);
        }
        snoozed = snoozed.filter(s => s.at > now);
        return snoozed.length ? Math.min(...snoozed.map(s => s.at)) : 0;
    }

    // Fires what came due in (covered, now] and arms the next one.
    function check() {
        const now = Clock.ms();
        if (now < covered)
            covered = now;
        const times = [fireDue(now), fireSnoozed(now)].filter(t => t > 0);
        const next = times.length ? Math.min(...times) : 0;
        covered = now;
        timer.interval = Math.max(1, Math.min(next ? next - now : 3600000, 3600000));
        timer.restart();
    }

    function icon(glyphName, color) {
        const fill = String(Theme.raised);
        const key = [glyphName, color, fill].map(x => String(x).replace("#", "")).join("-");
        return {
            path: iconDir + "/" + key + ".svg",
            svg: Notices.iconSvg(glyphName, String(Theme.legibleTint(color, 3)), fill, Theme.iconFont)
        };
    }

    function remind(e) {
        const actions = e.location ? [["maps", "Open in Maps"], ["snooze", "Snooze 10 min"]] : [["open", "Open"], ["snooze", "Snooze 10 min"]];
        post(e, icon(e.location ? "map_marker_outline" : "alarm", e.color), e.title, Notices.reminderBody(e, Clock.ms()), actions);
    }

    function invite(e) {
        post(e, icon("email_outline", e.color), "Invite: " + e.title, Notices.inviteBody(e), [["accepted", "Yes"], ["tentative", "Maybe"], ["declined", "No"]]);
    }

    function post(e, ic, summary, body, actions) {
        const args = ["notify-send", "--app-name=Calendar", "--hint=string:desktop-entry:isla-calendar", "--icon=" + ic.path, "--action=default=Open"];
        for (const [key, label] of actions)
            args.push("--action=" + key + "=" + label);
        sender.createObject(root, {
            eventId: e.id,
            command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && [ -s \"$1\" ] || printf '%s' \"$2\" > \"$1\"; shift 2; exec \"$@\"", "sh", ic.path, ic.svg].concat(args, ["--", summary, body])
        });
    }

    // A banner's answer (notify-send prints the action's key).
    function act(eventId, key) {
        const e = CalendarStore.find(eventId);
        if (key === "maps")
            CalendarStore.openMaps(eventId);
        else if (key === "snooze") {
            const at = Clock.ms() + 10 * 60000;
            snoozed = snoozed.concat([{
                    id: eventId,
                    at: at
                }]);
            CalendarStore.saved("I'll remind you at " + Dates.hm(at));
            check();
        } else if (key === "accepted" || key === "tentative" || key === "declined")
            CalendarStore.rsvp(eventId, key, "", e ? e.accountId : "", null);
        else if (key === "default" || key === "open")
            IslaState.openCalendar("", {
                day: e ? e.start : null,
                eventId: eventId
            });
    }

    function reset() {
        fired = {};
        snoozed = [];
        covered = Clock.ms();
        check();
    }

    Connections {
        target: CalendarStore

        function onRevisionChanged() {
            Qt.callLater(root.check);
        }
        function onInviteArrived(event) {
            root.invite(event);
        }
        function onResetting() {
            root.reset();
        }
    }

    // A jump of the dev clock starts the watch there: what the jump
    // skipped does not fire, a reminder due right now (1.5 s) does.
    Connections {
        target: Clock

        function onOffsetChanged() {
            root.covered = Clock.ms() - 1500;
            root.check();
        }
    }

    Timer {
        id: timer

        onTriggered: root.check()
    }

    Component {
        id: sender

        Process {
            id: proc

            property string eventId

            Component.onCompleted: proc.running = true
            stdout: StdioCollector {
                id: out

                onStreamFinished: {
                    const key = out.text.trim();
                    if (key !== "")
                        root.act(proc.eventId, key);
                    proc.destroy();
                }
            }
        }
    }
}
