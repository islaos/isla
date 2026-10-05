pragma Singleton

// WhatsApp links: the WhatsApp Web page for a whatsapp:// link, wa.me, a send link or a group invite.

import QtQuick
import Quickshell
import qs.apps.web

Singleton {
    id: root

    // The web links the desktop app would take, in the order they are
    // tried: [pattern, the page for its match].
    readonly property var webLinks: [
        [/^https?:\/\/(?:www\.)?wa\.me\/(\d*)\/?(?:\?([^#]*))?(?:#.*)?$/i, m => root.sendPage(Object.assign(WebPage.queryOf(m[2] || ""), { phone: m[1] }))],
        [/^https?:\/\/(?:api|web)\.whatsapp\.com\/send\/?(?:\?([^#]*))?(?:#.*)?$/i, m => root.sendPage(WebPage.queryOf(m[1] || ""))],
        [/^https?:\/\/web\.whatsapp\.com\/?(?:[?#].*)?$/i, m => ""],
        [/^https?:\/\/chat\.whatsapp\.com\/(?:invite\/)?([A-Za-z0-9]+)\/?(?:[?#].*)?$/i, m => root.joinPage(m[1])]
    ]

    // The WhatsApp Web page for a link the desktop app would take:
    // whatsapp://send?phone=&text=, wa.me/<phone>?text= and
    // api.whatsapp.com/send?phone= open that chat with the text in the
    // composer (never sent); whatsapp://chat?code= and chat.whatsapp.com/
    // <code> ask to join the group. "" opens WhatsApp as it is (a bare
    // whatsapp:// or web.whatsapp.com itself, which would otherwise take
    // the session over in a browser tab); null is a link it has no page
    // for.
    function webUrlOf(link) {
        const s = String(link).trim();
        const m = /^whatsapp:(?:\/\/)?([^?#]*)\??([^#]*)/i.exec(s);
        return m ? schemePage(m[1], WebPage.queryOf(m[2])) : webPage(s);
    }

    function sendPage(q) {
        const phone = String(q.phone || "").replace(/\D/g, "");
        const parts = [];
        if (phone !== "")
            parts.push("phone=" + phone);
        if (q.text)
            parts.push("text=" + encodeURIComponent(q.text));
        return "https://web.whatsapp.com/send" + (parts.length > 0 ? "?" + parts.join("&") : "");
    }

    function joinPage(code) {
        return /^[A-Za-z0-9]+$/.test(code) ? "https://web.whatsapp.com/accept?code=" + code : null;
    }

    // whatsapp://<path>?<query>.
    function schemePage(path, q) {
        const action = path.replace(/\/+$/, "").toLowerCase();
        if (action === "send")
            return sendPage(q);
        if (action === "chat" && q.code)
            return joinPage(q.code);
        return action === "" || action === "app" ? "" : null;
    }

    // wa.me, api.whatsapp.com, web.whatsapp.com and chat.whatsapp.com.
    function webPage(s) {
        for (const [pattern, page] of webLinks) {
            const m = pattern.exec(s);
            if (m)
                return page(m);
        }
        return null;
    }
}
