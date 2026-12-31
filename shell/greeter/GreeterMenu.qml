// The greeter's power menu: Sleep, Restart and Shut down, opened under the Power button on the surface (above the card, whose clip would cut it).
import QtQuick
import qs.services.lock
import qs.services.state
import qs.ui

// The mock's PowerMenu items on the island's ContextMenu: Sleep goes at
// once (LockPower.suspend), Restart and Shut down start the 10 s countdown
// on the card, Shut down in `danger`. Esc closes it and the keyboard goes
// back to the Power button.
ContextMenu {
    id: menu

    property Item anchorItem: null

    readonly property var choices: [
        {
            text: qsTrId("greeter.greeterMenu.sleep"),
            glyph: Theme.glyph.sleep,
            action: () => LockPower.suspend()
        },
        {
            text: qsTrId("greeter.greeterMenu.restart"),
            glyph: Theme.glyph.restart,
            action: () => LockPower.ask("reboot")
        },
        {
            text: qsTrId("greeter.greeterMenu.shutDown"),
            glyph: Theme.glyph.power,
            danger: true,
            action: () => LockPower.ask("poweroff")
        }
    ]

    function openAt(button) {
        anchorItem = button;
        const at = button.mapToItem(menu, -4, button.height + 4);
        popup(at.x, at.y, choices);
    }

    panelWidth: 236
    onClosed: if (anchorItem)
        anchorItem.forceActiveFocus()
}
