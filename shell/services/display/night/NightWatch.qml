// What wakes Night light: its deadline timer, the minute clock and a resume from suspend (a timer stops counting through one), the clock's offset, and Weather's place changing.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.system

Scope {
    id: root

    required property var session

    // Wakes the session in `ms` (0 or less: no wake).
    function arm(ms) {
        wake.interval = Math.max(1, Math.min(2147483000, ms));
        wake.running = session.deadline > 0;
    }

    Timer {
        id: wake

        onTriggered: root.session.evaluate(-1)
    }

    Connections {
        target: Clock

        function onMinuteChanged() {
            if (root.session.deadline > 0 && Clock.ms() >= root.session.deadline)
                root.session.evaluate(-1);
        }
        function onOffsetChanged() {
            root.session.evaluate(-1);
        }
    }

    Connections {
        target: IslaSystem

        function onResumed() {
            if (root.session.deadline > 0 && Clock.ms() >= root.session.deadline)
                root.session.evaluate(-1);
        }
    }

    Connections {
        target: Weather

        // Weather sets the latitude, then the longitude: a half-set place
        // plans nothing (schedule.js), the second change plans for real.
        function onLatitudeChanged() {
            root.session.placeMoved();
        }
        function onLongitudeChanged() {
            root.session.placeMoved();
        }
    }
}
