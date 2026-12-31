pragma Singleton

// Demo mode for screen recordings: hides messages, names, events and file names while on; never saved, off at every start.

import QtQuick
import Quickshell
import qs.services.state

// One switch the whole shell reads. While `active`:
// - the web apps' pages (Slack, WhatsApp, Discord, Telegram) blur what
//   people wrote and who they are (WebApp sets `html.isla-demo`, the
//   apps' demo CSS partials);
// - real notifications never show (critical ones neither) and read as
//   their app's name and "New message" wherever they are listed; only the
//   fakes DemoNotices sends present, and their replies are never sent;
// - the calendar shows invented titles, people and places (CalendarModel);
// - Mail shows invented accounts, people, subjects and bodies, and sends
//   nothing (MailStore, apps/mail/store/disguise.js);
// - Files blurs names outside `folder` (~/Demo);
// - music stays readable unless `hidesMusic` (Island settings).
// Turning it on or off logs "isla: demo mode on|off" and shows the demo
// OSD for a moment (Osd), nothing else that a recording would catch.
Singleton {
    id: root

    property bool active: false
    // Island settings, "Hide music too": the playing song in the island.
    readonly property bool hidesMusic: active && IslaState.demoHidesMusic
    // Files shows names in this folder and under it.
    readonly property string folder: Quickshell.env("HOME") + "/Demo" // i18n: not text

    function set(on) {
        if (active === on)
            return;
        active = on;
        console.log(`isla: demo mode ${on ? "on" : "off"}`); // i18n: not text
    }

    function toggle() {
        set(!active);
    }

    // Whether Files may show the names in `path` (a folder).
    function reveals(path) {
        const p = String(path);
        return !active || p === folder || p.startsWith(folder + "/");
    }

    // A stable pick from `list` for `seed` (an id): the same real item
    // always gets the same invented one.
    function pick(list, seed) {
        let h = 0x811c9dc5;
        const s = String(seed);
        for (let i = 0; i < s.length; i++)
            h = Math.imul(h ^ s.charCodeAt(i), 0x01000193) >>> 0;
        return list[h % list.length];
    }
}
