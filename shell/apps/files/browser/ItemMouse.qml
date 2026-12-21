// Pointer handling for list rows and grid tiles: select, open, context menu and drag.
import QtQuick

// Pointer handling shared by list rows and grid tiles: selection on press
// and click (Ctrl toggles, Shift extends), double-click opens, right click
// opens the context menu, and dragging past the threshold carries the
// selection on the desk's drag proxy. A press on an already selected item
// keeps the selection so several files can be dragged at once; the click
// that follows (without a drag) narrows it to the item. A left press
// outside `body` (the glyph and name, not the gaps around them) goes down
// to the view's RubberBand, so a drag from there draws the band.
MouseArea {
    id: area

    required property var desk
    required property int index
    // The list's or grid's RubberBand, and the part that counts as the item.
    property var band: null
    property Item body: null

    property bool dragged: false

    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    preventStealing: true
    drag.target: desk.dragProxy
    drag.threshold: 8

    onPressed: mouse => {
        if (mouse.button === Qt.LeftButton && band && band.bandEnabled && body && !body.contains(mapToItem(body, mouse.x, mouse.y))) {
            mouse.accepted = false;
            return;
        }
        dragged = false;
        desk.keyed = false;
        const pos = mapToItem(desk, mouse.x, mouse.y);
        desk.dragProxy.x = pos.x - 14;
        desk.dragProxy.y = pos.y - 14;
        desk.focusContent();
        if (mouse.button === Qt.RightButton) {
            if (!desk.selection.isSelected(index))
                desk.selection.selectOnly(index);
            desk.menus.openItemMenu(pos.x, pos.y);
            return;
        }
        if (!(mouse.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)) && !desk.selection.isSelected(index))
            desk.selection.selectOnly(index);
    }

    onClicked: mouse => {
        if (dragged || mouse.button !== Qt.LeftButton)
            return;
        if (mouse.modifiers & Qt.ControlModifier)
            desk.selection.toggle(index);
        else if (mouse.modifiers & Qt.ShiftModifier)
            desk.selection.selectRange(index);
        else
            desk.selection.selectOnly(index);
    }

    onDoubleClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            desk.opener.openIndex(index);
    }

    drag.onActiveChanged: {
        if (drag.active) {
            dragged = true;
            desk.dnd.start(desk.selection.selectedPaths(), false);
        }
    }

    onReleased: mouse => {
        if (desk.dnd.active)
            desk.dnd.finish(mouse.modifiers & Qt.ShiftModifier);
    }
}
