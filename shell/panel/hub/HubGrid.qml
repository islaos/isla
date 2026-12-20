pragma ComponentBehavior: Bound

// The hub's glances: a tile per static glance in the user's order (Home and Media aside), 3 per row, each opening its card from the panel.
import QtQuick
import qs.glances
import qs.services.state
import qs.ui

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

    signal menuRequested(var def, Item button, var open)

    readonly property int cols: 3
    readonly property int tileHeight: 48
    readonly property int gap: 8
    readonly property real tileWidth: (width - (cols - 1) * gap) / cols
    readonly property var names: IslaState.glanceOrder.filter(n => {
        if (n === "home" || n === "media" || IslaState.hubGlancesHidden.includes(n))
            return false;
        if (IslaState.glanceOptional.includes(n) && !IslaState.glancePill.includes(n))
            return false;
        const d = Glances.def(n);
        return d !== null && d.available;
    })
    readonly property int room: cols * 2
    readonly property int more: names.length > room ? names.length - (room - 1) : 0
    readonly property var shownNames: more > 0 ? names.slice(0, room - 1) : names
    // The "+N" tile counts as a place, so it takes keyboard focus too.
    readonly property int count: shownNames.length + (more > 0 ? 1 : 0)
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
        // The "+N" tile opens the first glance it folded away.
        if (deck && i >= 0 && i < count)
            deck.hub.open(entryFor(names[i]));
    }

    Repeater {
        model: grid.shownNames

        delegate: HubTile {
            id: tile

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
            onMenuRequested: grid.menuRequested(def, tile, () => grid.activate(index))
        }
    }

    Rectangle {
        id: moreTile

        visible: grid.more > 0
        x: ((grid.count - 1) % grid.cols) * (grid.tileWidth + grid.gap)
        y: Math.floor((grid.count - 1) / grid.cols) * (grid.tileHeight + grid.gap)
        width: grid.tileWidth
        height: grid.tileHeight
        radius: 16
        color: moreMouse.pressed ? Theme.over(Theme.fillPress, Theme.sheet) : moreMouse.containsMouse ? Theme.over(Theme.fillHover, Theme.sheet) : Theme.raised
        scale: moreMouse.pressed ? 0.97 : 1
        Accessible.role: Accessible.Button
        Accessible.name: grid.more + " more glances"
        Accessible.onPressAction: grid.activate(grid.count - 1)

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Text {
            anchors.centerIn: parent
            text: "+" + grid.more
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        HubRing {
            shown: grid.focusIndex === grid.count - 1
            cornerRadius: 16
        }

        MouseArea {
            id: moreMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: grid.activate(grid.count - 1)
        }
    }
}
