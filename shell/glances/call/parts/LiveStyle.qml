pragma Singleton

// What the live glances share: the live green, their glyphs, a seconds clock and the time formats.
import QtQuick
import Quickshell
import qs.apps.slack
import qs.services.calendar

// The call and meeting glances (gestures SPEC 2.4, 5) draw in the mock's
// live green; the island accent stays for countdowns and Entrar. `now`
// ticks every second while a huddle, an invite or a meeting is up.
Singleton {
    id: root

    readonly property color ok: "#5ccf8f"
    readonly property color okHalo: Qt.alpha(ok, 0.18)
    // Text and glyphs on a solid green or red button.
    readonly property color onSolid: "#000000"

    readonly property string phone: String.fromCodePoint(0xF03F2)
    readonly property string hangup: String.fromCodePoint(0xF03F5)
    readonly property string inTalk: String.fromCodePoint(0xF03F6)
    readonly property string microphone: String.fromCodePoint(0xF036C)
    readonly property string microphoneOff: String.fromCodePoint(0xF036D)
    readonly property string video: String.fromCodePoint(0xF0567)
    readonly property string videoOff: String.fromCodePoint(0xF0568)
    readonly property string videoOutline: String.fromCodePoint(0xF0BDC)
    readonly property string share: String.fromCodePoint(0xF1483)
    readonly property string openInNew: String.fromCodePoint(0xF03CC)
    readonly property string reply: String.fromCodePoint(0xF0368)
    readonly property string checkCircle: String.fromCodePoint(0xF05E0)
    readonly property string chevronUp: String.fromCodePoint(0xF0143)
    readonly property string calendarAlert: String.fromCodePoint(0xF0A31)
    readonly property string clockAlert: String.fromCodePoint(0xF0955)
    readonly property string clockOutline: String.fromCodePoint(0xF0150)
    readonly property string snooze: String.fromCodePoint(0xF068E)
    readonly property string cancel: String.fromCodePoint(0xF073A)
    readonly property string swap: String.fromCodePoint(0xF04E1)
    readonly property string copy: String.fromCodePoint(0xF018F)
    readonly property string mapMarker: String.fromCodePoint(0xF07D9)

    readonly property bool ticking: SlackCalls.huddle !== null || SlackCalls.invite !== null || Calendar.meeting !== null
    readonly property real now: clock.date.getTime()

    SystemClock {
        id: clock

        enabled: root.ticking
        precision: SystemClock.Seconds
    }

    // Seconds as speech: "9:12", "1:02:03" past an hour.
    function clockText(seconds: real): string {
        const s = Math.max(0, Math.round(Math.abs(seconds)));
        const pad = n => String(n).padStart(2, "0");
        if (s >= 3600)
            return Math.floor(s / 3600) + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60);
        return Math.floor(s / 60) + ":" + pad(s % 60);
    }

    // "14:00".
    function hm(date): string {
        return date ? Qt.formatTime(date, "HH:mm") : "";
    }
}
