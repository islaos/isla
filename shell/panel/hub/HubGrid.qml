pragma ComponentBehavior: Bound

// The hub's glances: a tile per static glance in the user's order (Home and Media aside), 3 per row, each opening its card from the panel.
import QtQuick
import qs.glances
import qs.services.state

// Every glance of IslaState.glanceOrder that has something to show
// (`available`), whether it is in the pill or on Home only: the grid
// keeps its places, so the hub reads the same each time. Home is the
// panel itself and Media is the media card above. An optional glance
// (IslaState.glanceOptional, the Scratchpad) has a tile only once it is
// in the pill. Tiles are 48 tall, 8 apart.
Item {
    id: grid

    property var deck: null
    property string screenName
    // The panel is on screen: the tiles' minis exist only then.
    property bool live: false
    // The tile the hub's keyboard focus is on, -1 for none.
    property int focusIndex: -1

    readonly property int cols: 3
    readonly property int tileHeight: 48
    readonly property int gap: 8
    readonly property real tileWidth: (width - (cols - 1) * gap) / cols
    readonly property var names: IslaState.glanceOrder.filter(n => {
        if (n === "home" || n === "media")
            return false;
        if (IslaState.glanceOptional.includes(n) && !IslaState.glancePill.includes(n))
            return false;
        const d = Glances.def(n);
        return d !== null && d.available;
    })
    readonly property int count: names.length
    readonly property int rows: Math.ceil(count / cols)

    implicitHeight: rows > 0 ? rows * tileHeight + (rows - 1) * gap : 0

    function entryFor(name) {
        return {
            key: name,
            id: name,
            kind: "glance",
            data: null
        };
    }

    function activate(i) {
        if (deck && i >= 0 && i < count)
            deck.hub.open(entryFor(names[i]));
    }

    Repeater {
        model: grid.names

        delegate: HubTile {
            required property string modelData
            required property int index

            x: (index % grid.cols) * (grid.tileWidth + grid.gap)
            y: Math.floor(index / grid.cols) * (grid.tileHeight + grid.gap)
            width: grid.tileWidth
            height: grid.tileHeight
            def: Glances.def(modelData)
            entry: grid.entryFor(modelData)
            deck: grid.deck
            screenName: grid.screenName
            live: grid.live
            focused: grid.focusIndex === index
            onActivated: grid.activate(index)
        }
    }
}
