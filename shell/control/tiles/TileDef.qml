// One Control center tile's definition: its title, glyph, state line and whether it is on, what a click toggles and what its chevron opens.
import QtQuick

// A new tile is one more file here plus a line in ControlTiles;
// the grid draws whatever ControlTiles lists. `available: false` leaves it
// out (no adapter, no CLI).
QtObject {
    property string key
    property string title
    property string glyph
    property string state
    property bool on: false
    property bool available: true
    // What the chevron opens, for screen readers ("Network settings").
    property string detailLabel
    // The Settings section the tile's right-click menu opens ("" for none).
    property string settingsSection
    // The menu's first row; the power tile says "Next mode".
    property string toggleLabel: on ? qsTrId("control.tileDef.turnOff") : qsTrId("control.tileDef.turnOn")

    // The main area's click: flip what the tile stands for.
    function toggle() {
    }

    // The chevron: `view` is the ControlView (go(page), deck).
    function detail(view) {
    }
}
