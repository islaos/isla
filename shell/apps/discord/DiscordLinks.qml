pragma Singleton

// Discord links: the Discord web page for a discord:// link, a channel or message link, or an invite.

import QtQuick
import Quickshell

Singleton {
    id: root

    // Discord's own hosts: the web app's, its old domain and its test
    // builds' (ptb., canary.), whose links all open on discord.com.
    readonly property string hosts: "(?:(?:www|ptb|canary)\\.)?discord(?:app)?\\.com"

    // The web links the desktop app would take, in the order they are
    // tried: [pattern, the page for its match].
    readonly property var webLinks: [
        [new RegExp(`^https?:\\/\\/${hosts}\\/(channels\\/[^?#\\s]+?)\\/?(?:[?#].*)?$`, "i"), m => root.page(m[1])],
        [new RegExp(`^https?:\\/\\/${hosts}\\/invite\\/([\\w-]+)\\/?(?:[?#].*)?$`, "i"), m => root.invitePage(m[1])],
        [/^https?:\/\/(?:www\.)?discord\.gg\/([\w-]+)\/?(?:[?#].*)?$/i, m => root.invitePage(m[1])],
        [new RegExp(`^https?:\\/\\/${hosts}\\/(?:app|channels\\/@me)?\\/?(?:[?#].*)?$`, "i"), m => ""]
    ]

    // The Discord web page for a link the desktop app would take:
    // discord://-/channels/<server>/<channel>[/<message>] and
    // discord.com/channels/... open that channel or message;
    // discord://-/invite/<code>, discord.gg/<code> and
    // discord.com/invite/<code> show the invite. "" opens Discord as it is
    // (a bare discord:// or discord.com/app); null is a link it has no page
    // for.
    function webUrlOf(link) {
        const s = String(link).trim();
        const m = /^discord:(?:\/\/)?(?:-|discord(?:app)?\.com)?\/*([^?#]*)/i.exec(s);
        return m ? schemePage(m[1]) : webPage(s);
    }

    function page(path) {
        return /^channels\/(?:@me|\d+)(?:\/\d+){0,2}$/.test(path) ? "https://discord.com/" + path : null;
    }

    function invitePage(code) {
        return /^[\w-]+$/.test(code) ? "https://discord.com/invite/" + code : null;
    }

    // discord://-/<path>, discord:///<path> or discord://discord.com/<path>.
    function schemePage(path) {
        const p = path.replace(/\/+$/, "");
        if (p === "" || p === "app" || p === "channels/@me")
            return "";
        const invite = /^invite\/(.+)$/i.exec(p);
        return invite ? invitePage(invite[1]) : page(p);
    }

    // discord.com (and its other hosts) and discord.gg.
    function webPage(s) {
        for (const [pattern, page] of webLinks) {
            const m = pattern.exec(s);
            if (m)
                return page(m);
        }
        return null;
    }
}
