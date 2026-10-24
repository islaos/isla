// A view's hold on the sampler: while `active` (the view on screen), its kinds are sampled at its interval; nothing otherwise.
import QtQuick

// Put one in each view that shows live numbers, active while it is
// visible: the pill row and a bubble (cpu, 2 s), the card (everything,
// 1 s). Sampler.qml merges the holds into the helper's one watch.
QtObject {
    id: watch

    property bool active: false
    property var kinds: []
    property int interval: 2000

    // Taken once, when complete: a binding would take a new one each time
    // another watch takes its own.
    property string owner: ""

    function apply() {
        if (owner === "")
            return;
        if (active && kinds.length > 0)
            Sampler.hold(owner, kinds, interval);
        else
            Sampler.release(owner);
    }

    onActiveChanged: apply()
    onKindsChanged: apply()
    onIntervalChanged: apply()
    Component.onCompleted: {
        owner = Sampler.owner();
        apply();
    }
    Component.onDestruction: Sampler.release(owner)
}
