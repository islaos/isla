pragma Singleton

// Slack page helpers: the scripts run around the client's loads, and readers for its title, workspaces and notifications.

import QtQuick
import Quickshell

Singleton {
    // Marks the web client itself (html.isla-client) from the first frame:
    // the styles restyle the client and give the sign-in pages, which Slack
    // draws dark on a transparent page, a white one.
    readonly property string clientMarker: `(() => {
    const mark = () => document.documentElement.classList.toggle("isla-client", location.hostname === "app.slack.com" && location.pathname.startsWith("/client"));
    if (document.documentElement)
        mark();
    else
        new MutationObserver((_, observer) => {
            if (document.documentElement) {
                observer.disconnect();
                mark();
            }
        }).observe(document, { childList: true });
})();`

    // Slack's "Launching <workspace>" page, which archives, profile and
    // file links pass through on their way to the desktop app (its
    // slack:// hand-off goes nowhere here): takes its "use Slack in your
    // browser" link at once, as a click on it would, so every such link
    // lands in the client. Run after each load: the user scripts do not
    // reach that page.
    readonly property string redirectFollower: `(() => {
    if (!document.querySelector("[data-qa=ssb_redirect_loading_page]"))
        return;
    const follow = () => {
        const link = [...document.querySelectorAll("[data-qa=loading_messages] a")].find(a => a.origin === location.origin && /^\\/(messages|client)\\//.test(a.pathname));
        if (link)
            link.click();
        return !!link;
    };
    if (follow())
        return;
    const observer = new MutationObserver(() => {
        if (follow())
            observer.disconnect();
    });
    observer.observe(document.body, { childList: true, subtree: true });
    setTimeout(() => observer.disconnect(), 15000);
})();`

    // The current workspace's count in the page title ("general (Channel)
    // - Team - 3 new items - Slack": the segment before the client name,
    // when it starts with a number), 0 for none.
    function titleCount(title) {
        const parts = String(title).split(" - ");
        const m = parts.length >= 3 ? /^(\d+)\s+\D/.exec(parts[parts.length - 2].trim()) : null;
        return m ? Number(m[1]) : 0;
    }

    // The workspaces in an "isla:teams:<json>" report (see Slack.teams),
    // checked field by field; null for a report that is not a list.
    function parseTeams(json) {
        let list;
        try {
            list = JSON.parse(json);
        } catch (e) {
            return null;
        }
        if (!Array.isArray(list))
            return null;
        return list.filter(t => t && /^[TE][A-Z0-9]+$/.test(t.id)).map(t => ({
                    id: t.id,
                    name: String(t.name || ""),
                    icon: /^https:\/\//.test(t.icon) ? t.icon : "",
                    initials: String(t.initials || "").slice(0, 2),
                    active: t.active === true,
                    mentions: Math.max(0, Number(t.mentions) || 0),
                    unread: t.unread === true,
                    signedOut: t.signedOut === true
                }));
    }

    // Slack titles a channel message with the channel last, in any
    // language ("New message in #channel", "Nova mensagem em #canal",
    // "[team] in #channel" with several workspaces) and a direct one with
    // the sender ("New message from Name"); its tag carries no conversation
    // id. So the shape decides, not the words: a title ending in a
    // `#channel`. A message that names someone (@) still banners: a
    // mention is why channel messages usually notify at all.
    function isChannelMessage(notification) {
        const inChannel = /(^|\s)#[^\s#]+$/.test(notification.title.trim());
        return inChannel && !notification.message.includes("@");
    }
}
