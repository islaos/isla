// A queued row's removal: fades and shrinks its row on the way out, and puts it back at once when the row's slot moves on.
import QtQuick

// Explicit, not a Behavior: a recycled slot's row must show its next item
// whole, with no fade in from the collapse.
QtObject {
    id: motion

    required property Item target
    property bool collapsing: false

    readonly property ParallelAnimation _out: ParallelAnimation {
        NumberAnimation {
            target: motion.target
            property: "opacity"
            to: 0
            duration: 200
            easing.type: Easing.InQuad
        }
        NumberAnimation {
            target: motion.target
            property: "scale"
            to: 0.96
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    onCollapsingChanged: {
        if (collapsing) {
            _out.restart();
            return;
        }
        _out.stop();
        target.opacity = 1;
        target.scale = 1;
    }
}
