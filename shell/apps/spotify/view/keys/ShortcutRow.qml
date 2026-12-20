pragma ComponentBehavior: Bound

// One shortcut in the sheet: its label on the left, its combos (alternatives joined by a slash) on the right.
import QtQuick
import qs.ui
import "shortcuts.js" as Shortcuts
import qs.services.state

Item {
    id: shortcutRow

    required property var modelData

    width: 254
    height: Shortcuts.ROW

    Accessible.role: Accessible.StaticText
    Accessible.name: shortcutRow.modelData.spoken

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, shortcutRow.width - keys.width - 10)
        text: shortcutRow.modelData.label
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Row {
        id: keys

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Repeater {
            model: shortcutRow.modelData.combos

            delegate: Row {
                id: combo

                required property var modelData
                required property int index

                spacing: 4

                // Alternatives are joined by a faint slash.
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: combo.index > 0
                    text: "/"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Repeater {
                        model: combo.modelData

                        delegate: ShortcutCap {}
                    }
                }
            }
        }
    }
}
