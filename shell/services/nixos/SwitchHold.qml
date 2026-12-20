// The NixOS switch's password dialog: whether polkit asks for a process of the island's own run, and the island yielding its grab and keyboard to that dialog.
import QtQuick
import qs.services.polkit

// polkit asks for a process of the island's switch (its run's pid in the
// request's ancestry, which isla-system reads from the kernel). The island
// yields its grab and keyboard to the dialog that asks for this switch's
// password: `holdsIsland` is on while it shows, off once its window has
// unmapped and 150 ms passed (as Modal.settle), so the keyboard the
// compositor hands back on the unmap is not lost. Other requests keep the
// island as it is.
QtObject {
    id: root

    required property int pid

    readonly property bool waiting: pid > 0 && Polkit.current !== null && (Polkit.current.ancestry ?? []).some(a => a.pid === pid)
    readonly property bool asking: Polkit.shown && waiting
    property bool holdsIsland: false

    onAskingChanged: if (asking) {
        release.stop();
        holdsIsland = true;
    } else {
        maybeRelease();
    }

    function maybeRelease() {
        if (holdsIsland && !asking && Polkit.mapped === 0)
            release.restart();
    }

    property Timer release: Timer {
        interval: 150
        onTriggered: root.holdsIsland = root.asking
    }

    property Connections mapped: Connections {
        target: Polkit

        function onMappedChanged() {
            root.maybeRelease();
        }
    }
}
