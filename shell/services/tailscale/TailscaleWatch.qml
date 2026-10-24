// A view's hold on the Tailscale watch: while `active` (the view on screen) tailscaled's state, peers and exit node follow it; nothing otherwise.
import QtQuick

// Put one in each view that shows Tailscale, active while it is visible
// (the pill row, a bubble, the hub tile, the card). Tailscale.qml merges
// the holds into the helper's one watch.
QtObject {
    id: watch

    property bool active: false

    // Taken once, when complete: a binding would take a new one each time
    // another watch takes its own.
    property string owner: ""

    function apply() {
        if (owner === "")
            return;
        if (active)
            Tailscale.hold(owner);
        else
            Tailscale.release(owner);
    }

    onActiveChanged: apply()
    Component.onCompleted: {
        owner = Tailscale.owner();
        apply();
    }
    Component.onDestruction: Tailscale.release(owner)
}
