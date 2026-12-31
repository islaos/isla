// The Do not disturb tile: notifications go to the history without a banner; its chevron opens the notifications screen.
import QtQuick
import qs.services.state

TileDef {
    key: "dnd"
    title: qsTrId("control.dndTile.doNotDisturb")
    on: IslaState.dnd
    glyph: on ? Theme.glyph.bellOff : Theme.glyph.bellOutline
    state: on ? qsTrId("control.dndTile.on") : qsTrId("control.dndTile.off")
    detailLabel: qsTrId("control.dndTile.notifications")

    function toggle() {
        IslaState.toggleDnd();
    }

    // From the Control center, so the screen's back returns here.
    function detail(view) {
        const d = view.deck;
        d.hub.run(() => d.openScreen("notifications"), "control");
    }
}
