// The Control center's tiles in the concept's order; the grid shows the available ones.
import QtQuick
import qs.control.display
import qs.control.tiles

// The concept's order is Wi-Fi, Bluetooth, Do not disturb, Night light,
// Power mode, Keep awake, VPN, Dark mode, Game mode; the slices that bring
// the others add their line in its place. Created with the front page, so
// the tiles' bindings exist only while it is on screen.
QtObject {
    readonly property list<TileDef> all: [
        WifiTile {},
        BluetoothTile {},
        DndTile {},
        NightTile {},
        PowerModeTile {},
        KeepAwakeTile {},
        VpnTile {},
        DarkModeTile {},
        GameModeTile {}
    ]
    readonly property var shown: all.filter(t => t.available)
}
