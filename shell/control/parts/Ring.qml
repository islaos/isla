// The Control center's keyboard focus ring: the hub's ring, scrolling the page so the focused control is in view.
import QtQuick
import qs.panel.hub

// Dropped in a control like HubRing. When it shows, the first interactive
// Flickable it sits in (the card's page, or the Settings app's main area
// around an embedded page) scrolls just enough to bring the control (and
// 12 px around it) into view, so the arrows can walk a long page.
HubRing {
    id: ring

    onShownChanged: if (shown)
        Qt.callLater(follow)

    function follow() {
        let up = ring.parent;
        while (up && !(up as Flickable)?.interactive)
            up = up.parent;
        const flick = up as Flickable;
        if (!flick || !ring.parent)
            return;
        const top = ring.parent.mapToItem(flick.contentItem, 0, 0).y - 12;
        const bottom = top + ring.parent.height + 24;
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top);
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = Math.min(flick.contentHeight - flick.height, bottom - flick.height);
    }
}
