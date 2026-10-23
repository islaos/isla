pragma Singleton

// Telegram links: the Telegram Web A page for a tg:// link or a t.me link.

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string web: "https://web.telegram.org/a/"

    // The Telegram Web A page for a link the desktop app would take. Web A
    // opens deep links itself from its #?tgaddr= fragment (a tg:// or
    // t.me link, encoded): the chat, channel, post, invite, sticker set or
    // bot a tg://resolve, tg://join or t.me/<name> link names. "" opens
    // Telegram as it is (a bare tg:// or web.telegram.org itself); null is
    // a link it has no page for (telegram.org's own site, other hosts).
    //
    // Web A reads the fragment once, as the document loads, and puts its
    // own back at once on any later change. The empty query ("/a/?#...")
    // makes the link another URL than the running page's "/a/", so setting
    // it is a real load rather than a fragment change; Web A drops it
    // with the fragment.
    function webUrlOf(link) {
        const s = String(link).trim();
        if (/^tg:(?:\/\/)?\/*$/i.test(s) || /^https?:\/\/web\.telegram\.org(?:\/[ak]?)?\/?(?:[?#].*)?$/i.test(s))
            return "";
        const scheme = /^tg:(?:\/\/)?([a-z_]+)(?:\?[^#\s]*)?$/i.exec(s);
        const short = /^https?:\/\/(?:www\.)?(?:t\.me|telegram\.me)\/([\w+$-][^?#\s]*)(?:\?[^#\s]*)?$/i.exec(s);
        if (scheme === null && short === null)
            return null;
        return web + "?#?tgaddr=" + encodeURIComponent(s);
    }
}
