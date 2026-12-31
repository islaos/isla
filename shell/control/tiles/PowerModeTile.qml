// The Power mode tile: cycles Power saver, Balanced and Performance, on while not Balanced; its chevron opens the Power page.
import QtQuick
import qs.services.power

TileDef {
    key: "power"
    title: qsTrId("control.powerModeTile.powerMode")
    on: Power.mode !== "balanced"
    glyph: Power.glyph(Power.mode)
    state: Power.name(Power.mode)
    detailLabel: qsTrId("control.powerModeTile.powerSettings")
    settingsSection: "power"
    toggleLabel: qsTrId("control.powerModeTile.nextMode")

    function toggle() {
        Power.cycle();
    }

    function detail(view) {
        view.go("power");
    }
}
