// The spring that slides a queued row by `shift`; a recycled slot handing the row another item snaps, so no motion carries over.
import QtQuick
import qs.services.state
import qs.ui.motion
import qs.ui

Item {
    id: motion

    property var row: ({})
    property real shift: 0
    readonly property real value: spring.value
    property string _key: ""
    property bool _fresh: false

    onRowChanged: {
        const key = row && row.key !== undefined ? String(row.key) : "";
        if (key === _key)
            return;
        _key = key;
        _fresh = true;
        Qt.callLater(() => {
            spring.snap();
            motion._fresh = false;
        });
    }

    Spring {
        id: spring

        target: motion.shift
        snaps: Theme.reducedMotion || motion._fresh
        response: 0.3
        dampingFraction: 0.8
    }
}
