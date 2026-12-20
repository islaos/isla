pragma ComponentBehavior: Bound

// A titled group of shortcuts in the sheet, revealed on its own beat.
import QtQuick
import qs.apps.spotify.kit
import qs.ui
import "shortcuts.js" as Shortcuts
import qs.services.state

Reveal {
    id: group

    required property var modelData
    required property int index
    property int column: 0

    width: 254
    height: Shortcuts.groupHeight(modelData.rows.length)
    delay: 70 + column * 30 + index * 40
    fromScale: 0.98

    Text {
        width: parent.width
        height: Shortcuts.GROUP
        verticalAlignment: Text.AlignVCenter
        text: group.modelData.title
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Column {
        y: Shortcuts.GROUP

        Repeater {
            model: group.modelData.rows

            delegate: ShortcutRow {}
        }
    }
}
