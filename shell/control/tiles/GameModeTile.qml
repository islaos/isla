// The Game mode tile: Do not disturb, the minimal pill, no animations or blur and Performance in one switch, naming the game GameMode runs; its chevron opens the Power page.
import QtQuick
import qs.services.power
import qs.services.state

TileDef {
    key: "game"
    title: qsTrId("control.gameModeTile.gameMode")
    on: GameMode.on
    glyph: Theme.glyph.gamepad
    state: !on ? qsTrId("control.gameModeTile.off") : GameMode.clientName !== "" ? qsTrId("control.gameModeTile.running").arg(GameMode.clientName) : qsTrId("control.gameModeTile.on")
    detailLabel: qsTrId("control.gameModeTile.powerSettings")
    settingsSection: "games"

    function toggle() {
        GameMode.toggle();
    }

    function detail(view) {
        view.go("power");
    }
}
