pragma Singleton

// Slack huddles for the island: the live huddle and the incoming invite the page script reports, and its controls.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.state

// What the island knows about Slack's huddles, read off the page by
// web/js/calls/ and reported as console messages that Slack.qml hands to
// `report`:
//   "isla:huddle:<json>"                  the huddle you are in, on every change:
//                                         {live, team, channel, people: [{id, name,
//                                         avatar, speaking, muted, me}], muted, video,
//                                         sharing}
//   "isla:huddle:end"                     you left it, or it ended
//   "isla:huddle:invite:<json>"           someone calls you: {id, from: {name, avatar},
//                                         channel, team}
//   "isla:huddle:invite-gone:<why>"       the invite left Slack's page: answered,
//                                         declined or missed
// The island's views (the call live glance and its ring in glances/call,
// reached from the panel too through its live strip) read `huddle`, `invite` and `endedAt`, and press Slack's
// own controls through `action`. A missed invite becomes a notification
// of its own ("Missed huddle", Open shows Slack; nothing calls back).
Singleton {
    id: root

    // The huddle you are in, or null: the last report plus `startedAt` (ms
    // since the epoch, stamped at the first live report: Slack does not
    // show when it began) and `speaker` (who speaks now, held 2 s after
    // they stop; else you).
    property var huddle: null
    // The incoming invite, or null: the report plus `at` (ms, when it came).
    property var invite: null
    // When the last huddle ended (ms), 0 before any; with the channel it was in.
    property real endedAt: 0
    property string endedChannel: ""

    property var lastSpeaker: null
    property real lastSpokeAt: 0

    signal inviteGone(var invite, string why)

    onInviteGone: (gone, why) => {
        if (why === "missed")
            notifyMissed(gone);
    }

    // Like WebApp.present: Slack's name and desktop entry, so the island
    // groups it with Slack's banners. No picture: the caller's avatar is
    // a remote URL and notify-send takes files only.
    function notifyMissed(gone) {
        const where = gone.channel !== "" ? `in #${gone.channel}` : "";
        const body = [gone.from.name, where].filter(part => part !== "").join(" ");
        const sender = missedNotifier.createObject(root, {
            command: ["notify-send", "--app-name=Slack", "--hint=string:desktop-entry:isla-slack", "--action=default=Open", "--", "Missed huddle", body]
        });
        sender.running = true;
    }

    function parse(json) {
        try {
            const value = JSON.parse(json);
            return value !== null && typeof value === "object" ? value : null;
        } catch (e) {
            return null;
        }
    }

    function person(p) {
        return {
            id: String(p.id || ""),
            name: String(p.name || ""),
            avatar: /^https:\/\//.test(p.avatar) ? p.avatar : "",
            speaking: p.speaking === true,
            muted: p.muted === true,
            me: p.me === true
        };
    }

    function speakerOf(people) {
        const now = Date.now();
        const speaking = people.find(p => p.speaking && !p.me) || people.find(p => p.speaking);
        if (speaking) {
            lastSpeaker = speaking;
            lastSpokeAt = now;
            return speaking;
        }
        if (lastSpeaker && now - lastSpokeAt < 2000)
            return people.find(p => p.id === lastSpeaker.id) || lastSpeaker;
        return people.find(p => p.me) || null;
    }

    function reportHuddle(json) {
        const r = parse(json);
        if (r === null || r.live !== true)
            return;
        const people = Array.isArray(r.people) ? r.people.filter(p => p && typeof p === "object").map(person) : [];
        huddle = {
            live: true,
            team: String(r.team || ""),
            channel: String(r.channel || ""),
            people: people,
            muted: r.muted === true,
            video: r.video === true,
            sharing: r.sharing === true,
            startedAt: huddle !== null ? huddle.startedAt : Date.now(),
            speaker: speakerOf(people)
        };
    }

    function reportInvite(json) {
        const r = parse(json);
        if (r === null)
            return;
        const from = r.from && typeof r.from === "object" ? r.from : {};
        invite = {
            id: String(r.id || ""),
            from: {
                name: String(from.name || ""),
                avatar: /^https:\/\//.test(from.avatar) ? from.avatar : ""
            },
            channel: String(r.channel || ""),
            team: String(r.team || ""),
            at: Date.now()
        };
    }

    // One "isla:huddle..." console message from the page.
    function report(message) {
        if (message === "isla:huddle:end") {
            if (huddle !== null) {
                endedChannel = huddle.channel;
                endedAt = Date.now();
            }
            huddle = null;
            lastSpeaker = null;
        } else if (message.startsWith("isla:huddle:invite:")) {
            reportInvite(message.slice(19));
        } else if (message.startsWith("isla:huddle:invite-gone:")) {
            const gone = invite;
            invite = null;
            if (gone !== null)
                inviteGone(gone, message.slice(24));
        } else if (message.startsWith("isla:huddle:")) {
            reportHuddle(message.slice(12));
        }
    }

    // Presses Slack's own control in the page: mute, video, share, leave,
    // join or decline (window.__isla.huddle, web/js/calls/).
    function action(name) {
        if (!["mute", "video", "share", "leave", "join", "decline"].includes(name) || Slack.view === null)
            return;
        Slack.view.runJavaScript(`window.__isla && window.__isla.huddle && window.__isla.huddle.${name}()`);
    }

    // The page went away (Quit): nothing of it is live any more.
    function reset() {
        huddle = null;
        invite = null;
        lastSpeaker = null;
    }

    // notify-send prints the action's name when it is invoked and exits
    // once the notification is closed either way.
    Component {
        id: missedNotifier

        Process {
            id: sender

            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "default")
                        IslaState.openWebApp("slack");
                    sender.destroy();
                }
            }
        }
    }
}
