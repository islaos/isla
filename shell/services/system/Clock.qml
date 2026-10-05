pragma Singleton

// One minute-precision clock shared by every island.

import QtQuick
import Quickshell

// One minute-precision clock shared by every island.
Singleton {
    readonly property date now: clock.date
    readonly property string time: Qt.formatTime(now, "HH:mm")
    readonly property string date: Qt.locale().toString(now, "dddd, MMMM d")

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }
}
