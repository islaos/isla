pragma Singleton

// Slack links: the web client's page for a slack:// deep link or a Slack web link.

import QtQuick
import Quickshell
import qs.apps.web

Singleton {
    id: root

    // The web client's page for a link the desktop app would take, "" for
    // anything else. The slack:// deep links: open, channel (Slack's own
    // permalinks send slack://channel?team=&id=&message=&thread_ts=&host=),
    // user (that person's profile, where Message starts the DM) and app,
    // with team and id; anything else opens the team's client. Slack's
    // https links (isSlackLink) load as they are.
    function webUrlOf(link) {
        const s = String(link).trim();
        const m = /^slack:(?:\/\/)?([^?#]*)\??([^#]*)/i.exec(s);
        if (m === null)
            return isSlackLink(s) ? s : "";
        return schemePage(m[1].split("/").filter(p => p !== ""), WebPage.queryOf(m[2]));
    }

    function safeId(v) {
        return /^[A-Za-z0-9]+$/.test(v || "") ? v : "";
    }

    function clientPage(team) {
        return "https://app.slack.com/client" + (team ? "/" + team : "");
    }

    // slack://<path>?<query>, `path` split at its slashes.
    function schemePage(path, q) {
        const action = (path[0] || "").toLowerCase();
        // slack://T123/magic-login/..., the sign-in links' form.
        const team = safeId(q.team) || (/^[TE][A-Z0-9]+$/.test(path[0] || "") ? path[0] : "");
        const id = safeId(q.id);
        if (action === "channel" && id)
            return channelPage(team, id, q);
        if (action === "user" && id)
            return "https://app.slack.com/team/" + id;
        if (action === "app" && id)
            return "https://slack.com/app_redirect?app=" + id + (team ? "&team=" + team : "");
        return clientPage(team);
    }

    // A conversation, or a message in it (and its thread).
    function channelPage(team, id, q) {
        const ts = v => /^\d+\.\d+$/.test(v || "") ? v : "";
        const thread = ts(q.thread_ts);
        const message = ts(q.message) || thread;
        // The path Slack's "use Slack in your browser" takes.
        if (message !== "")
            return "https://app.slack.com/messages/" + id + "/p" + message.replace(".", "") + (thread ? "?thread_ts=" + thread : "");
        return clientPage(team) + "/" + id;
    }

    // A Slack web link the client opens in the view: a workspace's
    // conversations, messages, files and profiles, not its sign-in, help
    // or marketing pages.
    function isSlackLink(url) {
        const m = /^https:\/\/([^/?#]+)(\/[^?#]*)?/i.exec(String(url));
        if (m === null || !(m[1].toLowerCase() === "slack.com" || m[1].toLowerCase().endsWith(".slack.com")) || /^(api|status|docs|slackhq)\./i.test(m[1]))
            return false;
        return /^\/(archives|messages|client|app_redirect|team|files)(\/|$)/.test(m[2] || "/");
    }
}
