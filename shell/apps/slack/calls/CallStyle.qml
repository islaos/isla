pragma Singleton

// Huddle colors, glyphs, the seconds clock and the text helpers the island's call views share.

import QtQuick
import Quickshell
import qs.apps.slack

// What every call view on the island shares: Slack's huddle green (the
// island accent stays for focus and selection), the Material glyphs the
// calls need, a seconds clock that only ticks while a huddle is live, and
// the small text helpers (timer, first names, initials).
Singleton {
    id: root

    // Slack's presence and huddle green, and the dark ink on it (SPEC).
    readonly property color green: "#2ec27e"
    readonly property color joinInk: "#06120c"

    readonly property string headphones: String.fromCodePoint(0xF02CB)
    readonly property string headphonesOff: String.fromCodePoint(0xF07CE)
    readonly property string microphone: String.fromCodePoint(0xF036C)
    readonly property string microphoneOff: String.fromCodePoint(0xF036D)
    readonly property string hangup: String.fromCodePoint(0xF03F5)
    readonly property string stop: String.fromCodePoint(0xF04DB)
    readonly property string share: String.fromCodePoint(0xF1483)

    // Now, to the second, while a huddle is live (its timers read it).
    readonly property date now: clock.date

    SystemClock {
        id: clock

        enabled: SlackCalls.huddle !== null
        precision: SystemClock.Seconds
    }

    // The time since `startedAt` as "mm:ss", "h:mm:ss" after an hour.
    function elapsed(startedAt: real): string {
        const total = Math.max(0, Math.floor((root.now.getTime() - startedAt) / 1000));
        const pad = n => String(n).padStart(2, "0");
        const h = Math.floor(total / 3600);
        const m = Math.floor(total / 60) % 60;
        return (h > 0 ? h + ":" + pad(m) : pad(m)) + ":" + pad(total % 60);
    }

    function firstName(name: string): string {
        return name.trim().split(/\s+/)[0] || name;
    }

    // The first two words' initials; one letter on small pictures.
    function initials(name: string, size: real): string {
        const letters = name.trim().split(/\s+/).filter(w => w !== "").slice(0, 2).map(w => w[0]).join("").toUpperCase();
        return (size >= 26 ? letters : letters.slice(0, 1)) || "?";
    }

    // A stable hue per name, for the initials tile while a picture loads.
    function hue(name: string): real {
        let h = 0;
        for (let i = 0; i < name.length; i++)
            h = (h * 31 + name.charCodeAt(i)) % 360;
        return h / 360;
    }

    // The workspace's name for a huddle's team (an id or a name), or "".
    function teamName(team: string): string {
        const found = Slack.teams.find(t => t.id === team || t.name === team);
        return found ? found.name : (/^[TE][A-Z0-9]+$/.test(team) ? "" : team);
    }
}
