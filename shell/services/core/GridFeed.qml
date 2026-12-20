pragma ComponentBehavior: Bound

// How a result grid fills: a reply landing during the page's open motion waits for its end, and new rows join the grid four per tick, so a page of tiles is built over a few frames instead of in one (a stall on a slow CPU).
import QtQuick
import Quickshell

Scope {
    id: root

    // The grid's ListModel the rows are appended to.
    required property ListModel model
    // Rows waiting to join the grid.
    property var queue: []
    // The reply that landed during the open motion.
    property var held: null
    readonly property bool opening: motion.running

    // The held reply's turn has come.
    signal released(var result)

    // The page opens: replies wait for its motion (about half a second).
    function begin() {
        motion.restart();
    }

    function discard() {
        held = null;
    }

    // true when the reply waits for the open motion.
    function hold(result) {
        if (!motion.running)
            return false;
        held = result;
        return true;
    }

    // Drops what still waits to join the grid.
    function clear() {
        dribble.stop();
        queue = [];
    }

    function add(rows) {
        queue = queue.concat(rows);
        dribble.start();
    }

    Timer {
        id: motion

        interval: 500
        onTriggered: {
            const result = root.held;
            root.held = null;
            if (result)
                root.released(result);
        }
    }

    Timer {
        id: dribble

        interval: 16
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            for (const row of root.queue.slice(0, 4))
                root.model.append(row);
            root.queue = root.queue.slice(4);
            if (root.queue.length === 0)
                stop();
        }
    }
}
