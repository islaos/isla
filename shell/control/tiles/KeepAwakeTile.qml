// The Keep awake tile: no idle lock and no monitors off for the duration chosen last, with the time left; its chevron opens the Power page.
import QtQuick
import qs.services.power
import qs.services.state
import "../../services/power/power.js" as Words

// The time left ticks only while the tile exists, that is while the
// Control center's front is on screen (ControlTiles).
TileDef {
    readonly property AwakeLeft left: AwakeLeft {
        active: true
    }

    key: "awake"
    title: qsTrId("control.keepAwakeTile.keepAwake")
    on: KeepAwake.on
    glyph: Theme.glyph.coffee
    state: on ? Words.awakeState(left.minutes) : qsTrId("control.keepAwakeTile.off")
    detailLabel: qsTrId("control.keepAwakeTile.powerSettings")
    settingsSection: "power"

    function toggle() {
        KeepAwake.toggle();
    }

    function detail(view) {
        view.go("power");
    }
}
