// Keep awake's time left in whole minutes for a view that shows it: ticks at each minute's turn, and only while `active`.
import QtQuick
import qs.services.system
import "power.js" as Words

// KeepAwake itself waits on one deadline; a line that shows the minutes
// left (the Power page, the tile) makes one of these with `active` while it
// is on screen. `minutes` is -1 while Keep awake has no end, 0 while off.
// Time is the wall clock (Clock.ms()); each refresh also lets KeepAwake
// end a deadline that passed while the machine slept.
Item {
    id: left

    property bool active: false
    property real now: Clock.ms()
    readonly property int minutes: !KeepAwake.on ? 0 : KeepAwake.until <= 0 ? -1 : Words.minutesLeft(KeepAwake.until, now)

    function refresh() {
        now = Clock.ms();
        KeepAwake.check();
    }

    onActiveChanged: refresh()

    Connections {
        target: KeepAwake

        function onUntilChanged() {
            left.refresh();
        }
    }

    // The next turn of a minute left, a little after it; each tick moves
    // `now`, which sets the next interval. Only while the deadline is ahead.
    Timer {
        interval: Math.max(50, (KeepAwake.until - left.now) % 60000 + 50)
        running: left.active && KeepAwake.on && KeepAwake.until > left.now
        repeat: true
        onTriggered: left.refresh()
    }
}
