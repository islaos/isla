// One blocked site or app on the Focus page: its name and a dim line, and Remove, which waits outside the window.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.services.state

// An InfoRow (no hover) with a small Remove at its end, off while the
// block is on (`removable`). `focused` lights Remove for the page keys.
InfoRow {
    id: row

    property bool removable: true
    property bool focused: false

    signal removed

    function press() {
        remove.press();
    }

    PillButton {
        id: remove

        small: true
        text: qsTrId("settings.entryRow.remove")
        available: row.removable
        focused: row.focused
        onClicked: row.removed()
    }
}
