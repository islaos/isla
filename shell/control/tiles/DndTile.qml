// The Do not disturb tile: notifications go to the history without a banner; its chevron opens the notifications screen.
import QtQuick
import qs.services.state

TileDef {
    key: "dnd"
    title: qsTr("Do not disturb")
    on: IslaState.dnd
    glyph: on ? Theme.glyph.bellOff : Theme.glyph.bellOutline
    state: on ? qsTr("On") : qsTr("Off")
    detailLabel: qsTr("Notifications")

    function toggle() {
        IslaState.toggleDnd();
    }

    // From the Control center, so the screen's back returns here.
    function detail(view) {
        const d = view.deck;
        d.hub.run(() => d.openScreen("notifications"), "control");
    }
}
