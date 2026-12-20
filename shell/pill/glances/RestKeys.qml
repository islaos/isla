// The island's key item: Esc closes the top deck layer; at rest Enter and Space press it, `/` opens the launcher.
import QtQuick
import qs.services.state

// The window gives the pill layer-shell keyboard focus (on demand) while it
// is hovered at rest, like the launcher and the hub grab keys, and forwards
// the key events here. Not live while any activity or card is open: those
// take the keys themselves.
Item {
    id: rest

    required property var deck
    // The pill is resting: hovered, nothing open, no card or menu out.
    required property bool live

    focus: true
    Keys.onEscapePressed: deck.pressEscape()
    Keys.onPressed: event => {
        if (!live)
            return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            deck.activate("click");
            event.accepted = true;
        } else if (event.key === Qt.Key_Slash) {
            IslaState.openLauncher();
            event.accepted = true;
        }
    }
}
