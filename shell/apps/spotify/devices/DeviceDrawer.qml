// The device drawer under the player (Ctrl+D, the device chip). Stub until the queue and devices area lands.
import QtQuick

// Contract: SpotifyView places it under the player at full
// width and grows the island by `contentHeight` while `open`; keys go
// through handleKey() first while open; closeRequested() asks to fold it.
Item {
    id: drawer

    property bool open: false
    readonly property real contentHeight: 0

    signal closeRequested

    function handleKey(event) {
        return false;
    }
}
