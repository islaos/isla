pragma Singleton

// The calendar pill surfaces' "now" (dev clock offset included): each second while something is within the hour, else on the minute.
import QtQuick
import Quickshell
import qs.services.calendar
import qs.services.system

// calendar-final SPEC 6.3: the shared minute Clock drives everything, plus
// a 1 s timer while an event is under 60 min away, running, or a meeting
// is live. `now` is ms since the epoch, read through Clock.ms().
Singleton {
    id: root

    property real now: Clock.ms()
    readonly property bool fast: {
        if (Calendar.meeting !== null)
            return true;
        const soon = now + 3600000;
        for (const e of Calendar.today)
            if (!e.allDay && !e.long && e.start.getTime() < soon && e.end.getTime() > now)
                return true;
        return false;
    }

    function tick() {
        now = Clock.ms();
    }

    Connections {
        target: Clock

        function onNowChanged() {
            root.tick();
        }
        function onOffsetChanged() {
            root.tick();
        }
    }

    Timer {
        running: Calendar.ready
        repeat: true
        interval: root.fast ? 1000 : 15000
        onTriggered: root.tick()
    }
}
