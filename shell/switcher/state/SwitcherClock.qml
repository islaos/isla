// The switcher's three timers: the show delay, the idle timeout and the wait for the overlay to let go of the keyboard.
import QtQuick
import qs.services.modal

QtObject {
    id: clock

    // The Switcher singleton (passed in: it imports this folder).
    required property var owner
    readonly property alias reveal: reveal
    readonly property alias idle: idle
    readonly property alias settle: settle

    property Timer revealTimer: Timer {
        id: reveal

        interval: clock.owner.showDelay
        // A card that arrived during the show delay wins: the switcher
        // ends instead of taking the keyboard over it.
        onTriggered: {
            if (clock.owner.armed && !Modal.up)
                clock.owner.shown = true;
            else
                clock.owner.cancel();
        }
    }

    property Timer idleTimer: Timer {
        id: idle

        interval: clock.owner.timeout
        onTriggered: clock.owner.cancel()
    }

    property Timer settleTimer: Timer {
        id: settle

        interval: 250
        onTriggered: clock.owner.flush()
    }
}
