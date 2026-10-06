// The deck's edit mode: the chips row that reorders and hides glances.
import QtQuick

// SPEC 4.6: `on` while the chips row is up. Slice B draws it
// (shell/pill/edit) and applies the order through IslaState.setIslandPref.
QtObject {
    required property var deck

    property bool on: false

    function enter() {
        deck.close("edit");
        on = true;
    }

    // Applies the new order (always: Esc applies too) and leaves.
    function exit(apply) {
        on = false;
    }
}
