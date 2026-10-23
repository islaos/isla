pragma ComponentBehavior: Bound

// The Control center's tile grid: 3 columns, 8 apart, a row of 88 px tiles per three, whatever ControlTiles lists.
import QtQuick
import qs.control.tiles

// Two keyboard stops per tile (its main area, then its chevron), so the
// hub keys see 6 per row: Left and Right walk the areas, Up and Down the
// rows. activate(i) presses stop `i`.
Item {
    id: grid

    required property var view
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property int cols: 3
    readonly property int gap: 8
    readonly property real tileWidth: (width - (cols - 1) * gap) / cols
    readonly property var tiles: list.shown
    readonly property int rows: Math.ceil(tiles.length / cols)
    readonly property int stops: tiles.length * 2

    function activate(i) {
        const t = tiles[Math.floor(i / 2)];
        if (!t)
            return;
        if (i % 2 === 0)
            t.toggle();
        else
            t.detail(view);
    }

    implicitHeight: rows > 0 ? rows * 88 + (rows - 1) * gap : 0

    ControlTiles {
        id: list
    }

    Repeater {
        model: grid.tiles

        delegate: Tile {
            required property var modelData
            required property int index

            x: (index % grid.cols) * (grid.tileWidth + grid.gap)
            y: Math.floor(index / grid.cols) * (88 + grid.gap)
            width: grid.tileWidth
            def: modelData
            view: grid.view
            focusedArea: Math.floor(grid.focusIndex / 2) !== index ? "" : grid.focusIndex % 2 === 0 ? "main" : "more"
        }
    }
}
