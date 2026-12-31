// The store's way out to the browser and the clipboard: Meet with the right account, Maps, the event page, copying the link.
import QtQuick
import Quickshell
import qs.services.core

// Links open through xdg-open, as the web apps' do, so the session's link
// policy (the Chrome profile per account) applies. `authuser` makes Meet
// and Google Calendar open as the event's own account (SPEC 7). In demo
// mode Join and the browser open the real call and account (`real`,
// disguise.js); what they copy and toast is what the screen shows.
QtObject {
    id: links

    // CalendarStore: find(), saved().
    required property var store

    function open(url) {
        AppLaunch.openLink(url);
    }

    function meetUrl(e) {
        const r = e.real || e;
        const base = r.meetCode ? "https://meet.google.com/" + r.meetCode : r.meetUrl;
        return base + (base.includes("?") ? "&" : "?") + "authuser=" + encodeURIComponent(r.account);
    }

    // Opens the event's call; true when it has one.
    function join(id) {
        const e = store.find(id);
        if (!e || !e.meetUrl)
            return false;
        open(meetUrl(e));
        store.saved(qsTrId("calendar.calendarLinks.openingMeetAs").arg(e.account));
        return true;
    }

    function copyLink(id) {
        const e = store.find(id);
        if (!e)
            return;
        const url = e.meetUrl || e.htmlLink;
        Quickshell.clipboardText = url;
        store.saved(e.meetUrl ? qsTrId("calendar.calendarLinks.linkCopied").arg(url.replace(/^https:\/\//, "")) : qsTrId("calendar.calendarLinks.eventLinkCopied"));
    }

    function openMaps(id) {
        const e = store.find(id);
        const place = e ? e.location || e.room : "";
        if (!place)
            return;
        open("https://www.google.com/maps/search/?api=1&query=" + encodeURIComponent(place));
        store.saved(qsTrId("calendar.calendarLinks.openingInMaps").arg(place.split(",")[0]));
    }

    function openInBrowser(id) {
        const e = store.find(id);
        if (!e || !e.htmlLink)
            return;
        open(e.htmlLink + (e.htmlLink.includes("?") ? "&" : "?") + "authuser=" + encodeURIComponent((e.real || e).account));
        store.saved(qsTrId("calendar.calendarLinks.openingTheEventInThe").arg(e.account));
    }
}
