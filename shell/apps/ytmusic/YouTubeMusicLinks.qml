pragma Singleton

// YouTube Music links: the music.youtube.com page for a link, Google's sign-in hosts, and the song in a page title.

import QtQuick
import Quickshell
import qs.apps.web

Singleton {
    id: root

    // The music.youtube.com page for a link to it: a song (watch?v=), a
    // playlist, an album or artist page (browse/, channel/), a search.
    // "" opens YouTube Music as it is (its bare home); null is a link it
    // has no page for (www.youtube.com videos, other hosts). http and the
    // m. host become the https desktop page.
    function webUrlOf(link) {
        const m = /^https?:\/\/(?:m\.)?music\.youtube\.com(\/[^\s#]*)?(?:#.*)?$/i.exec(String(link).trim());
        if (m === null)
            return null;
        const path = m[1] ?? "";
        return path === "" || path === "/" ? "" : "https://music.youtube.com" + path;
    }

    // Google's sign-in on its own hosts, and YouTube's sign-in, consent
    // and sign-out redirects, which the page walks through to sign in.
    function isSignIn(url) {
        const host = WebPage.hostOf(url);
        if (["accounts.google.com", "accounts.youtube.com", "consent.youtube.com", "consent.google.com"].includes(host) || /^accounts\.google\.[a-z.]+$/.test(host))
            return true;
        return host === "www.youtube.com" && /^https?:\/\/[^/]+\/(?:signin|logout|ServiceLogin)\b/i.test(url);
    }

    // The song a page title names: "<song> | YouTube Music" (or with a
    // hyphen) while one is loaded; "" for the bare "YouTube Music".
    function songOf(title) {
        const m = /^(.*\S)\s+[|-]\s+YouTube Music$/.exec(String(title).trim());
        return m ? m[1] : "";
    }
}
