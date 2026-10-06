pragma Singleton

// One minute-precision clock shared by every island, with the dev clock offset the calendar scenes set.

import QtQuick
import Quickshell

// `offset` (ms) moves the island's time: 0 in normal runs; the dev IPC
// (`isladevclock`, ISLA_DEV=1) sets it so the calendar's scenes play at
// their own moment. Calendar and live meeting code reads time through
// `ms()` and `now`, never `Date.now()`.
Singleton {
    id: root

    property real offset: 0
    // Minute steps of the moved time: with an offset the clock ticks each
    // second so the minute turns when the moved time's minute does.
    readonly property date now: new Date(Math.floor((clock.date.getTime() + offset) / 60000) * 60000)
    readonly property string time: Qt.formatTime(now, "HH:mm")
    readonly property string date: Qt.locale().toString(now, "dddd, MMMM d")

    // The current time in ms, to the millisecond, offset included.
    function ms(): real {
        return Date.now() + offset;
    }

    SystemClock {
        id: clock

        precision: root.offset === 0 ? SystemClock.Minutes : SystemClock.Seconds
    }
}
