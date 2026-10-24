// A window being dragged to another workspace: a copy of its tile that follows the pointer over the card, which the cells' drop areas see.
import QtQuick

// The tile's MouseArea drags this (drag.target), placed over the tile on
// press; the tile itself hides while its copy is lifted. A drop on a cell
// moves the window there (WorkspaceCell); anywhere else it falls back.
Item {
    id: ghost

    // The HyprlandToplevel and the WindowTile carried.
    property var toplevel: null
    property Item tile: null
    property bool lifted: false

    // Over `item` before a drag may start; the drop lands where the
    // pointer (`px`, `py` in the item) is.
    function take(item, window, px, py) {
        const p = item.mapToItem(parent, 0, 0);
        x = p.x;
        y = p.y;
        width = item.width;
        height = item.height;
        Drag.hotSpot.x = px;
        Drag.hotSpot.y = py;
        tile = item;
        toplevel = window;
    }

    function lift() {
        lifted = true;
    }

    // The button went up: dropped on whatever cell is under the copy.
    function drop() {
        if (lifted)
            Drag.drop();
        release();
    }

    function release() {
        lifted = false;
        tile = null;
        toplevel = null;
    }

    visible: lifted
    z: 1
    Drag.active: lifted
    Drag.keys: ["isla-window"]
    Drag.source: ghost

    ShaderEffectSource {
        anchors.fill: parent
        sourceItem: ghost.lifted ? ghost.tile : null
        hideSource: true
    }
}
