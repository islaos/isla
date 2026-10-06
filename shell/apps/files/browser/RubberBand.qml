// Empty space under the Desk's list and grid: clears the selection and draws the rubber band.
import QtQuick
import qs.services.state

// Empty space in the Desk's list and grid, and the rubber band drawn from
// it. Placed inside the view's Flickable (so it lives in the content item,
// under the rows) and as tall as the content. Rows pass down left presses
// that miss their glyph and name (ItemMouse `body`), so a press here is on
// nothing (clears the selection, right click opens the folder menu) or
// beside an item (selects it on click, like a press on the item).
//
// A left press that moves past the threshold draws the band in content
// coordinates (so it stays anchored while the view scrolls) and selects
// what it touches, live. Ctrl or Shift adds to the selection the drag
// started with; a plain drag replaces it. Holding the pointer near or past
// the top or bottom edge scrolls, faster the further out it is.
MouseArea {
    id: band

    required property ItemView view
    required property var desk
    // (x, y, width, height) in content coordinates => entry indexes.
    required property var indexesIn
    // Off: empty space still clicks, but a drag flicks the view as before.
    property bool bandEnabled: true

    // True from the threshold until the release.
    property bool dragging: false
    // The press became a band, so its release is no click.
    property bool banded: false
    property bool additive: false
    // The entry beside the press, or -1 on empty space.
    property int pressIndex: -1
    property real pressX: 0
    property real pressY: 0
    property real originX: 0
    property real originY: 0
    // The pointer in view coordinates, kept for the autoscroll.
    property real pointerX: 0
    property real pointerY: 0
    // The selection the band adds to, and what it touched last.
    property var base: ({})
    property string touched: ""

    readonly property real threshold: 8
    readonly property real edge: 36
    // How far into (or past) the top or bottom edge zone the pointer is.
    readonly property real scrollDepth: pointerY < edge ? edge - pointerY : pointerY - (view.height - edge)

    // ItemViews keep their declared children; this one scrolls with the
    // rows, under them.
    parent: view.contentItem
    z: -1
    y: view.originY
    width: view.width
    height: Math.max(view.height, view.contentHeight)
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    // A drag here draws the band instead of flicking the view.
    preventStealing: bandEnabled

    onPressed: mouse => {
        desk.focusContent();
        if (mouse.button === Qt.RightButton) {
            desk.selection.clear();
            const pos = mapToItem(desk, mouse.x, mouse.y);
            desk.menus.openFolderMenu(pos.x, pos.y);
            return;
        }
        additive = (mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) !== 0;
        pressIndex = view.indexAt(mouse.x + x, mouse.y + y);
        if (pressIndex < 0) {
            if (!additive)
                desk.selection.clear();
        } else if (!additive && !desk.selection.isSelected(pressIndex)) {
            desk.selection.selectOnly(pressIndex);
        }
        const at = mapToItem(view, mouse.x, mouse.y);
        pressX = at.x;
        pressY = at.y;
        banded = false;
    }

    onPositionChanged: mouse => {
        if (!(mouse.buttons & Qt.LeftButton))
            return;
        const at = mapToItem(view, mouse.x, mouse.y);
        if (!dragging) {
            if (!bandEnabled || Math.hypot(at.x - pressX, at.y - pressY) < threshold)
                return;
            base = additive ? Object.assign({}, desk.selection.paths) : ({});
            originX = pressX + view.contentX;
            originY = pressY + view.contentY;
            touched = "";
            banded = true;
            dragging = true;
        }
        pointerX = at.x;
        pointerY = at.y;
        select();
    }

    onReleased: dragging = false
    onCanceled: dragging = false

    onClicked: mouse => {
        if (banded || mouse.button !== Qt.LeftButton || pressIndex < 0)
            return;
        if (mouse.modifiers & Qt.ControlModifier)
            desk.selection.toggle(pressIndex);
        else if (mouse.modifiers & Qt.ShiftModifier)
            desk.selection.selectRange(pressIndex);
        else
            desk.selection.selectOnly(pressIndex);
    }

    onDoubleClicked: mouse => {
        if (mouse.button === Qt.LeftButton && pressIndex >= 0)
            desk.opener.openIndex(pressIndex);
    }

    // The band in content coordinates, kept inside the content.
    function area() {
        const top = view.originY;
        const bottom = top + Math.max(view.contentHeight, view.height);
        const clampX = v => Math.max(0, Math.min(view.width, v));
        const clampY = v => Math.max(top, Math.min(bottom, v));
        const x1 = clampX(originX), x2 = clampX(pointerX + view.contentX);
        const y1 = clampY(originY), y2 = clampY(pointerY + view.contentY);
        return Qt.rect(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1));
    }

    function select() {
        const r = area();
        rect.x = r.x;
        rect.y = r.y;
        rect.width = r.width;
        rect.height = r.height;
        const hits = indexesIn(r.x, r.y, r.width, r.height);
        const key = hits.join(",");
        if (key === touched)
            return;
        touched = key;
        const next = Object.assign({}, base);
        const entries = desk.folder.entries;
        for (const i of hits) {
            if (entries[i])
                next[entries[i].path] = true;
        }
        desk.selection.set(next);
    }

    // Over the rows: this area sits under them.
    Rectangle {
        id: rect

        parent: band.view.contentItem
        z: 100
        radius: Math.min(6, width / 2, height / 2)
        color: Qt.alpha(Theme.accent, 0.14)
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.75)
        opacity: band.dragging ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: band.dragging ? 90 : 220
                easing.type: Easing.OutCubic
            }
        }
    }

    // Autoscroll: the speed grows with how far into (or past) the edge
    // zone the pointer is, and the band follows the content. It steps on
    // every frame (60 px per 16 ms at most), only while the pointer is in
    // the zone, so it moves at the monitor's refresh rate and idles at rest.
    FrameAnimation {
        running: band.dragging && band.scrollDepth > 0
        onTriggered: {
            const view = band.view;
            const top = view.originY;
            const bottom = top + view.contentHeight - view.height;
            if (bottom <= top)
                return;
            const ticks = Math.min(frameTime, 1 / 30) / 0.016;
            const step = Math.min(60, 1 + band.scrollDepth * 0.3) * ticks * (band.pointerY < band.edge ? -1 : 1);
            const next = Math.max(top, Math.min(bottom, view.contentY + step));
            if (next === view.contentY)
                return;
            view.contentY = next;
            band.select();
        }
    }
}
