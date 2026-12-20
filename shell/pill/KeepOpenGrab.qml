// Controller for KeepOpen: the brief keyboard-less reopen of the layer when the focus grab returns over a kept app.
import QtQuick

// The grab rested over a kept app, so Hyprland may have given the keys
// to a window behind. A grab started then, with the layer on demand all
// along, ends at once; so when the grab comes back (the launcher, the
// menu card, keep open off) the layer opens the way it does from rest:
// no keyboard for a moment (`reopening`), then on demand with the grab.
Item {
    id: grab

    // KeepOpen's `on` and the window's `grabWanted`.
    property bool kept: false
    property bool grabWanted: false

    property bool rested: false
    readonly property bool reopening: reopen.running

    onKeptChanged: if (kept && !grabWanted)
        rested = true
    onGrabWantedChanged: {
        if (!grabWanted) {
            if (kept)
                rested = true;
        } else if (rested) {
            rested = false;
            reopen.restart();
        }
    }

    Timer {
        id: reopen

        interval: 50
    }
}
