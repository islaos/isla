// Runs what the overview was closed for (a workspace, a window) once its overlay has let go of the keyboard.
import QtQuick
import Quickshell

// Hyprland refuses to focus a window while an exclusive layer holds the
// keyboard, so going somewhere waits until the overlay lets it go
// (`holdsKeys`), or `settle` at most.
Scope {
    id: defer

    // The overview singleton this serves.
    required property var ov
    property var pending: null

    function later(run) {
        if (!ov.shown)
            return;
        ov.close();
        pending = run;
        if (ov.holdsKeys)
            settle.restart();
        else
            flush();
    }

    function flush() {
        settle.stop();
        const run = pending;
        pending = null;
        if (run)
            run();
    }

    Connections {
        target: defer.ov

        function onHoldsKeysChanged() {
            if (!defer.ov.holdsKeys && defer.pending !== null)
                defer.flush();
        }
    }

    Timer {
        id: settle

        interval: 250
        onTriggered: defer.flush()
    }
}
