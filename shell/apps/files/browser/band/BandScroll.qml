// Autoscroll for the rubber band: the speed grows with how far into (or past) the edge zone the pointer is, and the band follows the content.
import QtQuick

// It steps on every frame (60 px per 16 ms at most), only while the pointer
// is in the zone, so it moves at the monitor's refresh rate and idles at rest.
FrameAnimation {
    id: scroll

    required property ItemView view
    required property real depth
    required property real pointerY
    required property real edge
    signal scrolled

    onTriggered: {
        const top = view.originY;
        const bottom = top + view.contentHeight - view.height;
        if (bottom <= top)
            return;
        const ticks = Math.min(frameTime, 1 / 30) / 0.016;
        const step = Math.min(60, 1 + depth * 0.3) * ticks * (pointerY < edge ? -1 : 1);
        const next = Math.max(top, Math.min(bottom, view.contentY + step));
        if (next === view.contentY)
            return;
        view.contentY = next;
        scrolled();
    }
}
