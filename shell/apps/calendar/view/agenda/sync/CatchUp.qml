pragma ComponentBehavior: Bound
// Closed: the minute's work spread over frames, the items first (only
// rebuilt when the minute moves them), then `chunk` slots per step.
import QtQuick

Timer {
    id: catchUp

    required property var list
    readonly property int chunk: 16
    property int next: -1

    function begin() {
        next = -1;
        restart();
    }

    interval: 16
    repeat: true
    onTriggered: {
        if (next < 0) {
            list.minuteTick();
            next = 0;
            return;
        }
        const end = Math.min(next + chunk, list.count);
        for (; next < end; next++) {
            const slot = list.itemAtIndex(next);
            if (slot)
                slot.lagNow = list.now;
        }
        if (next >= list.count)
            stop();
    }
}
