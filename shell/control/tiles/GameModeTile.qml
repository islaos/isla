// The Game mode tile: Do not disturb, the minimal pill, no animations or blur and Performance in one switch, naming the game GameMode runs; its chevron opens the Power page.
import QtQuick
import qs.services.power
import qs.services.state

TileDef {
    key: "game"
    title: qsTr("Game mode")
    on: GameMode.on
    glyph: Theme.glyph.gamepad
    state: !on ? qsTr("Off") : GameMode.clientName !== "" ? qsTr("%1 running").arg(GameMode.clientName) : qsTr("On")
    detailLabel: qsTr("Power settings")
    settingsSection: "games"

    function toggle() {
        GameMode.toggle();
    }

    function detail(view) {
        view.go("power");
    }
}
