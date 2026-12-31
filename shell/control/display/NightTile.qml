// The Night light tile: on or off over its schedule (NightLight), until when or when it next turns on; its chevron opens the Display page.
import QtQuick
import qs.control.tiles
import qs.services.display
import qs.services.state

// Kept with the Display page it opens (tiles/ is at its file limit). A
// click forces the other state: in Manual it stays, on a schedule it holds
// until the schedule's next change ("Until 06:12", "At sunset").
TileDef {
    key: "night"
    title: qsTrId("control.nightTile.nightLight")
    on: NightLight.active
    glyph: Theme.glyph.sunThermometer
    state: NightLight.tileState
    detailLabel: qsTrId("control.nightTile.displaySettings")
    settingsSection: "displays"

    function toggle() {
        NightLight.toggle();
    }

    function detail(view) {
        view.go("display");
    }
}
