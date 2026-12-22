// The Power mode tile: cycles Power saver, Balanced and Performance, on while not Balanced; its chevron opens the Power page.
import QtQuick
import qs.services.power

TileDef {
    key: "power"
    title: qsTr("Power mode")
    on: Power.mode !== "balanced"
    glyph: Power.glyph(Power.mode)
    state: Power.name(Power.mode)
    detailLabel: qsTr("Power settings")
    settingsSection: "power"
    toggleLabel: qsTr("Next mode")

    function toggle() {
        Power.cycle();
    }

    function detail(view) {
        view.go("power");
    }
}
