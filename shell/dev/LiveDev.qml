// Dev IPC for the live glances: a fake Slack huddle and invite (isladevcall); the meeting phases (isladevmeet) are MeetDev's.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.apps.slack
import qs.dev.live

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

    MeetDev {}
}
