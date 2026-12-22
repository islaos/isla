pragma Singleton

// One minute-precision clock shared by every island, turning on the minute, with the dev clock offset the calendar scenes set.

import QtQuick
import Quickshell
import qs.services.i18n

// `offset` (ms) moves the island's time: 0 in normal runs; the dev IPC
// (`isladevclock`, ISLA_DEV=1) sets it so the calendar's scenes play at
// their own moment. Calendar and live meeting code reads time through
// `ms()` and `now`, never `Date.now()`.
//
// Not Quickshell's SystemClock: its one-minute timer is one Qt makes very
// coarse (20 s or more: rounded to a whole second, so up to 500 ms early)
// and it takes an early fire as the turn, so the minute turned (and
// everything reading it ran) at a fixed moment up to half a second before
// it, :59.76 on the desk. Here each wait aims short of the turn and the
// next one covers what is left, so `now` turns at the minute, a few ms
// after it at most (the next frame's tick while something animates).
Singleton {
    id: root

    property real offset: 0
    // The current minute of the moved time, in ms since the epoch.
    property real minute: 0
    readonly property date now: new Date(minute)
    readonly property string time: Qt.formatTime(now, "HH:mm") // i18n: not text
    //: A date format: weekday, month, day.
    readonly property string date: I18n.locale.toString(now, qsTr("dddd, MMMM d"))
    // Today, short ("Tue, Oct 27" in English): the expanded pill's date.
    //: A short date format: weekday, month, day.
    readonly property string shortDate: I18n.locale.toString(now, qsTr("ddd, MMM d"))

    // The current time in ms, to the millisecond, offset included.
    function ms(): real {
        return Date.now() + offset;
    }

    // Takes the minute and waits for the next turn: a very coarse wait
    // lands within 500 ms of its aim, a coarse one within 5% of it, so
    // the long wait ends about a second before and each shorter one at 90%
    // of what is left; under 20 ms Qt keeps time exactly.
    function tick(): void {
        const t = ms();
        const m = Math.floor(t / 60000) * 60000;
        if (m !== minute)
            minute = m;
        const left = m + 60000 - t;
        turn.interval = left > 2000 ? left - 1000 : left > 20 ? Math.floor(left * 0.9) : Math.max(1, Math.ceil(left));
        turn.restart();
    }

    onOffsetChanged: tick()
    Component.onCompleted: tick()

    Timer {
        id: turn

        onTriggered: root.tick()
    }
}
