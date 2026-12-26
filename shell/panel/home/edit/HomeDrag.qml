// A pointer drag on the grid, to move a widget or resize it by its grip: a preview until the release.
import QtQuick
import qs.panel.home
import qs.panel.home.layout
import "../layout/ops.js" as Ops

QtObject {
    id: drag

    required property var owner
    // The widget being dragged or resized, "" for none.
    property string target: ""
    property bool moving: false
    property var preview: null
    // The dragged widget's top left, in the grid's own space.
    property real x: 0
    property real y: 0
    property point grab
    property string cellKey

    function lift(wid, at, origin) {
        target = wid;
        moving = true;
        owner.selected = wid;
        grab = Qt.point(at.x - origin.x, at.y - origin.y);
        x = origin.x;
        y = origin.y;
        cellKey = "";
        preview = HomeLayout.shown;
    }

    // `at` in the grid's space; the neighbours make room for the cell under it.
    function follow(at, pitchX, pitchY) {
        if (!moving)
            return;
        x = at.x - grab.x;
        y = at.y - grab.y;
        const cx = Math.max(0, Math.round(x / pitchX)), cy = Math.max(0, Math.round(y / pitchY));
        const key = cx + "," + cy;
        if (key !== cellKey) {
            cellKey = key;
            preview = Ops.place(Widgets.specs, HomeLayout.shown, target, cx, cy);
        }
    }

    // The grip: the size closest to `w` by `h` cells.
    function stretch(wid, w, h) {
        target = wid;
        const item = (preview ?? HomeLayout.shown).find(i => i.id === wid);
        const size = Ops.nearest(Widgets.specs[wid], w, h);
        if (item && item.size !== size)
            preview = Ops.resize(Widgets.specs, HomeLayout.shown, wid, size);
    }

    function drop() {
        const next = preview;
        cancel();
        HomeLayout.commit(next);
    }

    function cancel() {
        moving = false;
        target = "";
        preview = null;
    }
}
