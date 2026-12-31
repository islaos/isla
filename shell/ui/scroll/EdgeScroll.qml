// The hover scroll bar of a Flickable, ListView or GridView: a ScrollRail over its right edge, shown only while the pointer is there.
import QtQuick

// Declare `EdgeScroll {}` inside the flickable (or set `flickable` when
// it sits elsewhere): once created it moves itself onto the flickable
// item, not its contentItem, so it never scrolls with the content, the
// way Qt's own ScrollBar attaches. A flickable narrower than its pane
// (a centred column) sets `edge` to that pane, its parent: the rail then
// sits on the pane's right edge, level with the flickable. It follows
// `visibleArea` in C++, which already counts originY and the margins,
// shows only while the content is taller than the view, and a press or
// drag on it jumps there at once.
ScrollRail {
    id: rail

    property Flickable flickable: null
    // The flickable's parent to sit on instead of the flickable itself.
    property Item edge: null

    readonly property real ratio: flickable ? flickable.visibleArea.heightRatio : 1

    x: parent ? parent.width - width : 0
    y: edge && flickable ? flickable.y : 0
    height: flickable ? flickable.height : 0
    visible: flickable !== null && ratio < 0.999
    source: flickable ? flickable.visibleArea : null
    sourceProperty: "yPosition"
    range: 1 - ratio
    thumbHeight: Math.max(32, Math.round(height * ratio))

    onSeek: fraction => {
        const f = rail.flickable;
        const top = f.originY - f.topMargin;
        const span = f.contentHeight + f.topMargin + f.bottomMargin - f.height;
        f.cancelFlick();
        f.contentY = top + fraction * Math.max(0, span);
    }

    Component.onCompleted: {
        // Declared inside a Flickable, the parent is its contentItem; a
        // ListView or GridView may hand over the view itself.
        if (!flickable && parent)
            flickable = (parent as Flickable) ?? (parent.parent as Flickable);
        if (!flickable) {
            console.warn("EdgeScroll: no Flickable around it"); // i18n: not text
            return;
        }
        parent = edge ?? flickable;
    }
}
