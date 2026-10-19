// Dev IPC for the live glances: a fake Slack huddle and invite (isladevcall) and the meeting phases (isladevmeet).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.slack
import qs.services.calendar

// isladevcall (through SlackCalls.report, the page's own path):
//   ring(app, who, where)  an invite from `who` in `where` ("#plataforma").
//                          App "whatsapp" (the WhatsApp page reports no
//                          calls) rings as a direct Slack huddle from
//                          `who` instead: no channel, and the huddle it
//                          starts has just `who` (speaking) and you
//   answer()               the invite is answered: a huddle at 0:00
//   live()                 a huddle 5:12 in (Bruno, Ana, Diego, Elisa;
//                          Diego speaking; or the direct one after a
//                          "whatsapp" ring), answering a ringing invite
//   mute()                 toggles the huddle's mic
//   end()                  declines a ringing invite, else ends the huddle
//                          (the 2.6 s "Chamada encerrada" note)
// isladevmeet:
//   phase(name)            Calendar.meeting in `name` (arrive, count, wait,
//                          start, late, call, ended, conflict) with the
//                          mock's Daily do squad (data.js): start 9:12
//                          away at arrive and conflict, 6:40 at count, 1:48
//                          at wait, now at start, 3 min ago at late; in a
//                          call 0:47 in; ended 32 min. "gone" clears the
//                          meeting. A fake backend answers Entrar (call),
//                          Adiar (nothing), Não vou (gone), the choice
//                          (wait, or count for "later"). The qs CLI reads a
//                          bare "wait" as its own subcommand: pass
//                          `phase -- wait` (or " wait"; names are trimmed).
Scope {
    id: dev

    // The caller of a "whatsapp" ring: the huddle it starts is direct.
    property string direct: ""

    function person(id, name, speaking, me) {
        return {
            id: id,
            name: name,
            avatar: "",
            speaking: speaking,
            muted: false,
            me: me
        };
    }

    function huddleReport(extra) {
        const people = [["Bruno", false], ["Ana", false], ["Diego", true], ["Elisa", false]].map(([name, speaking], i) => dev.person("U" + i, name, speaking, false));
        const r = Object.assign({
            live: true,
            team: "Isla",
            channel: "plataforma",
            people: people,
            muted: false,
            video: false,
            sharing: false
        }, SlackCalls.huddle ?? {}, extra);
        SlackCalls.report("isla:huddle:" + JSON.stringify(r));
    }

    function startHuddle(secondsIn) {
        if (SlackCalls.invite !== null)
            SlackCalls.report("isla:huddle:invite-gone:answered");
        huddleReport(SlackCalls.huddle === null && dev.direct !== "" ? {
            channel: "",
            people: [dev.person("U0", dev.direct, true, false), dev.person("U9", "Você", false, true)]
        } : {});
        SlackCalls.huddle = Object.assign({}, SlackCalls.huddle, {
            startedAt: Date.now() - secondsIn * 1000
        });
    }

    IpcHandler {
        target: "isladevcall"

        function ring(app: string, who: string, where: string): string {
            dev.direct = app === "whatsapp" ? who || "Ana" : "";
            SlackCalls.report("isla:huddle:invite:" + JSON.stringify({
                id: "I" + Date.now(),
                from: {
                    name: who || "Bruno"
                },
                channel: dev.direct !== "" ? "" : (where || "plataforma").replace(/^#/, ""),
                team: "Isla"
            }));
            return dev.direct !== "" ? "ok (no WhatsApp call signal: a direct Slack huddle)" : "ok";
        }

        function answer(): string {
            dev.startHuddle(0);
            return "ok";
        }

        function live(): string {
            dev.startHuddle(312);
            return "ok";
        }

        function mute(): string {
            if (SlackCalls.huddle === null)
                return "no huddle";
            dev.huddleReport({
                muted: !SlackCalls.huddle.muted
            });
            return SlackCalls.huddle.muted ? "muted" : "unmuted";
        }

        function end(): string {
            dev.direct = "";
            if (SlackCalls.invite !== null)
                SlackCalls.report("isla:huddle:invite-gone:declined");
            else
                SlackCalls.report("isla:huddle:end");
            return "ok";
        }
    }

    // Answers the waiting room's buttons and the quick actions.
    QtObject {
        id: backend

        function join(id) {
            dev.meet("call");
        }
        function snooze(id, minutes) {
        }
        function decline(id) {
            dev.meet("gone");
        }
        function dismiss(id) {
            dev.meet("gone");
        }
        function choose(id) {
            dev.meet(id === "later" ? "count" : "wait");
        }
        function openApp() {
        }
        function openEvent(id) {
        }
    }

    function event(id, title, lead, minutes, extra) {
        const start = new Date(Date.now() + lead * 1000);
        return Object.assign({
            id: id,
            title: title,
            start: start,
            end: new Date(start.getTime() + minutes * 60000),
            allDay: false,
            calendar: "Trabalho",
            color: "#5fb4f0",
            location: "",
            meetUrl: "https://meet.google.com/xkp-qwrt-tyu",
            meetCode: "xkp-qwrt-tyu",
            account: "voce@trabalho.example",
            organizer: {
                name: "Carla",
                avatar: ""
            },
            attendees: [["Carla", "accepted"], ["Diego", "accepted"], ["Elisa", "accepted"], ["Bruno", "accepted"], ["Felipe", "tentative"], ["Gabi", "declined"]].map(([name, response]) => ({
                        name: name,
                        avatar: "",
                        response: response,
                        self: false
                    })),
            response: "accepted"
        }, extra ?? {});
    }

    function meet(name) {
        if (name === "gone") {
            Calendar.meeting = null;
            return;
        }
        const lead = ({
                arrive: 552,
                count: 400,
                wait: 108,
                start: 0,
                late: -180,
                call: -47,
                ended: -1920,
                conflict: 552
            })[name] ?? 552;
        const daily = event("daily", "Daily do squad", lead, 15);
        const now = Date.now();
        Calendar.backend = backend;
        Calendar.today = [daily];
        Calendar.ready = true;
        Calendar.meeting = {
            event: daily,
            phase: name,
            options: name === "conflict" ? [daily, event("interview", "Entrevista técnica", lead, 45, {
                        color: "#f6a04d",
                        location: "Sala 3, presencial",
                        meetUrl: "",
                        meetCode: "",
                        attendees: ["Hugo", "Ana"].map(n => ({
                                    name: n,
                                    avatar: "",
                                    response: "accepted",
                                    self: false
                                }))
                    })] : [],
            joinedAt: name === "call" ? now - 47000 : name === "ended" ? now - 1920000 : 0,
            endedAt: name === "ended" ? now : 0
        };
    }

    IpcHandler {
        target: "isladevmeet"

        function phase(phaseName: string): string {
            const name = phaseName.trim();
            const known = ["arrive", "count", "wait", "start", "late", "call", "ended", "conflict", "gone"];
            if (!known.includes(name))
                return "unknown phase: " + known.join(", ");
            dev.meet(name);
            return "ok";
        }
    }
}
