// A fast-scroll bar over a springing list's right edge: the hover ScrollRail, plus an index bubble beside the thumb while it is dragged.
import QtQuick

// Place it over the list's right edge, as tall as the list. `source` is
// the list's Spring (its `value` is the offset), `contentHeight` and
// `viewport` its sizes. Hidden at rest like every ScrollRail; dragging
// the thumb or pressing the track emits seek() with the offset to show,
// and while dragging, the bubble shows `key` (the row window's index key)
// 3 px to the left, centred on the thumb.
ScrollRail {
    id: bar

    property real contentHeight: 0
    property real viewport: height
    property string key: ""

    readonly property real scrollRange: Math.max(0, contentHeight - viewport)

    // The list should show `offset` at once.
    signal seekOffset(real offset)

    // Set here, not bound: the thumb moves every frame of any scroll.
    function placeBubble() {
        const t = thumb;
        if (t)
            bubble.y = Math.max(0, Math.min(height - bubble.height, t.y + t.height / 2 - bubble.height / 2));
    }

    visible: scrollRange > 1
    range: scrollRange
    thumbHeight: contentHeight > 0 ? Math.max(32, Math.round(height * viewport / contentHeight)) : height

    onSeek: fraction => {
        bar.seekOffset(fraction * bar.scrollRange);
        bar.placeBubble();
    }
    onDraggingChanged: placeBubble()

    IndexBubble {
        id: bubble

        anchors.right: parent.left
        anchors.rightMargin: 3
        text: bar.key
        shown: bar.dragging
    }
}
