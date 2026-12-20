// Clear all with Undo: the history is hidden at once and dismissed for real once the Undo window has passed.
import QtQuick
import qs.services.island

// The mock's "Clear all undoes instead of asking": start() hides every
// notification in `held` (NotificationCenter.history leaves them out) and
// empties Pending; undo() within `window` brings them all back, and when
// the time is up commit() dismisses them. A second clear commits the first
// one at once, and a sender closing one meanwhile just drops it.
QtObject {
    id: clear

    // The Undo window (the mock's toast: 5.6 s with Undo).
    readonly property int window: 5600
    // Hidden from the history, waiting for the window to pass.
    property var held: []
    readonly property bool active: held.length > 0
    property var kept: []

    // `all` the tracked notifications, oldest first, as the server lists them.
    function start(all) {
        commit();
        kept = Pending.items.slice();
        held = all.slice();
        Pending.clear();
        timer.restart();
    }

    // The immediate path (dev tools): everything goes now, no way back.
    function run(all, undoable) {
        if (undoable) {
            start(all);
            return;
        }
        commit();
        Pending.clear();
        for (const n of all.slice())
            n.dismiss();
    }

    function undo() {
        timer.stop();
        const back = kept.slice().reverse();
        held = [];
        kept = [];
        for (const n of back)
            Pending.add(n);
    }

    function commit() {
        timer.stop();
        const gone = held;
        held = [];
        kept = [];
        for (const n of gone)
            n.dismiss();
    }

    property Timer timer: Timer {
        interval: clear.window
        onTriggered: clear.commit()
    }
}
