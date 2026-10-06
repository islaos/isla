// The store's way out to the browser and the clipboard: Meet with the right account, Maps, the event page, copying the link.
import QtQuick
import Quickshell

// Links open through xdg-open, as the web apps' do, so the session's link
// policy (the Chrome profile per account) applies. `authuser` makes Meet
// and Google Calendar open as the event's own account (SPEC 7).
QtObject {
    id: links

    // CalendarStore: find(), saved().
    required property var store

    function open(url) {
        Quickshell.execDetached(["xdg-open", url]);
    }

    function meetUrl(e) {
        const base = e.meetCode ? "https://meet.google.com/" + e.meetCode : e.meetUrl;
        return base + (base.includes("?") ? "&" : "?") + "authuser=" + encodeURIComponent(e.account);
    }

    // Opens the event's call; true when it has one.
    function join(id) {
        const e = store.find(id);
        if (!e || !e.meetUrl)
            return false;
        open(meetUrl(e));
        store.saved("Opening Meet as " + e.account);
        return true;
    }

    function copyLink(id) {
        const e = store.find(id);
        if (!e)
            return;
        const url = e.meetUrl || e.htmlLink;
        Quickshell.clipboardText = url;
        store.saved(e.meetUrl ? "Link copied: " + url.replace(/^https:\/\//, "") : "Event link copied");
    }

    function openMaps(id) {
        const e = store.find(id);
        const place = e ? e.location || e.room : "";
        if (!place)
            return;
        open("https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(place));
        store.saved("Opening in Maps: " + place.split(",")[0]);
    }

    function openInBrowser(id) {
        const e = store.find(id);
        if (!e || !e.htmlLink)
            return;
        open(e.htmlLink + (e.htmlLink.includes("?") ? "&" : "?") + "authuser=" + encodeURIComponent(e.account));
        store.saved("Opening the event in the browser · " + e.account);
    }
}
