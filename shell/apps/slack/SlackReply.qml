pragma Singleton

// Slack replies from a banner: the page script that finds what a notification answers and posts the reply.

import QtQuick
import Quickshell

// Slack's browser notification carries no conversation, only a tag made of
// the message's timestamp (`tag_<ts>`, see Slack's browserNotificationOptions)
// and a click handler that closes over the channel. The channel comes from
// Slack's own real-time socket instead: `capture`, run in the page from its
// first frame, wraps WebSocket and remembers, by ts, the workspace (the
// socket's `gateway_server`, "<team>-<n>"), channel and thread of each
// event a notification can come from: "message" (a message in a channel or
// a DM) and "desktop_notification" (a reply in a followed thread). A
// notification's target is the entry its tag names, as {team, channel,
// thread} ("" thread for a message outside one).
//
// The reply goes through the page, as Slack Web posts: chat.postMessage on
// the workspace's own API host with the page's token (localConfig_v2) and
// cookie, `thread_ts` when the message sat in a thread. `_x_gantry=true` is
// what makes Slack answer the client's origin rather than "*", which a
// request with credentials needs. The token never leaves the page.
//
// The page contract every web app's reply script keeps (PageNotifier,
// PageReplies; WhatsApp's is web/js/reply.js): window.__islaReply.target(tag)
// gives the target as a string, "" for none; send(target, text, id)
// reports through the console as "isla:reply:<id>:ok" or ":fail".
Singleton {
    readonly property string capture: `(() => {
    if (window.__islaReply)
        return;
    const seen = new Map();
    const kinds = ["message", "desktop_notification"];
    const remember = (socket, data) => {
        if (typeof data !== "string" || !kinds.some(kind => data.indexOf('"type":"' + kind + '"') !== -1))
            return;
        let event;
        try {
            event = JSON.parse(data);
        } catch (e) {
            return;
        }
        if (!kinds.includes(event.type) || !event.ts || !event.channel || event.hidden)
            return;
        const gateway = /^([TE][A-Z0-9]+)-/.exec(new URL(socket.url).searchParams.get("gateway_server") || "");
        if (!gateway)
            return;
        const thread = event.thread_ts && event.thread_ts !== event.ts ? event.thread_ts : "";
        const target = { team: gateway[1], channel: event.channel, thread: thread };
        // Slack tags with the event's id, else its ts; a
        // desktop_notification may carry the message's ts as msg.
        for (const key of [event.id, event.ts, event.msg])
            if (typeof key === "string" && key !== "")
                seen.set(key, target);
        while (seen.size > 600)
            seen.delete(seen.keys().next().value);
    };
    const Native = window.WebSocket;
    window.WebSocket = new Proxy(Native, {
        construct(target, args) {
            const socket = Reflect.construct(target, args);
            socket.addEventListener("message", e => remember(socket, e.data));
            return socket;
        }
    });
    const valid = t => t && /^[TE][A-Z0-9]+$/.test(t.team) && /^[CDG][A-Z0-9]+$/.test(t.channel) && /^(\\d+\\.\\d+)?$/.test(t.thread);
    const escape = text => text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    const post = async (target, text) => {
        const team = (JSON.parse(localStorage.getItem("localConfig_v2") || "{}").teams || {})[target.team];
        if (!team || !team.token || !/^https:\\/\\/[^/]+\\.slack\\.com\\/$/.test(team.url))
            return false;
        const form = new FormData();
        form.append("token", team.token);
        form.append("channel", target.channel);
        form.append("text", escape(text));
        if (target.thread)
            form.append("thread_ts", target.thread);
        const response = await fetch(team.url + "api/chat.postMessage?_x_gantry=true&slack_route=" + target.team, { method: "POST", body: form, credentials: "include" });
        return (await response.json()).ok === true;
    };
    window.__islaReply = {
        target(tag) {
            const m = /^tag_(.+)$/.exec(String(tag));
            const hit = m && seen.get(m[1]);
            return hit ? JSON.stringify(hit) : "";
        },
        send(target, text, id) {
            let parsed = null;
            try {
                parsed = JSON.parse(target);
            } catch (e) {}
            const done = ok => console.log("isla:reply:" + id + ":" + (ok ? "ok" : "fail"));
            if (!valid(parsed) || typeof text !== "string" || text.trim() === "")
                done(false);
            else
                post(parsed, text).then(done, () => done(false));
        }
    };
})();`
}
