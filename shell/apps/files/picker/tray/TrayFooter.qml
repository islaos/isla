// The picker tray's footer: key hints on the left, Esc and the Attach button on the right.
import QtQuick
import qs.apps.files
import qs.apps.files.picker

// Fills the tray; the two rows sit on its bottom edge.
Item {
    id: footer

    required property TrayController controller
    required property real factor

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Math.round(20 * footer.factor)
        anchors.verticalCenter: footRight.verticalCenter
        spacing: Math.round(14 * footer.factor)

        PickHint {
            factor: footer.factor
            keys: ["Left", "Right"] // i18n: not text
            label: qsTr("Move")
        }
        PickHint {
            factor: footer.factor
            keys: ["Space"] // i18n: not text
            label: qsTr("Select")
        }
        PickHint {
            factor: footer.factor
            keys: ["P"]
            label: qsTr("Preview")
        }
        PickHint {
            factor: footer.factor
            keys: ["Up"] // i18n: not text
            label: qsTr("Back")
            visible: footer.controller.stack.length > 0
        }
        PickHint {
            factor: footer.factor
            keys: ["Tab"] // i18n: not text
            label: qsTr("Places")
            visible: footer.controller.stack.length === 0
        }
    }

    Row {
        id: footRight

        anchors.right: parent.right
        anchors.rightMargin: Math.round(12 * footer.factor)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(12 * footer.factor)
        spacing: Math.round(14 * footer.factor)

        PickHint {
            anchors.verticalCenter: parent.verticalCenter
            factor: footer.factor
            keys: ["Esc"] // i18n: not text
            label: qsTr("Cancel")
        }

        PickButton {
            size: Math.round(40 * footer.factor)
            accent: true
            glyph: FileIcons.attach
            text: footer.controller.selected.length > 0 ? qsTr("Attach %1").arg(footer.controller.selected.length) : qsTr("Attach")
            available: footer.controller.selected.length > 0 || (footer.controller.entries[footer.controller.cursor] !== undefined && !footer.controller.entries[footer.controller.cursor].dir)
            onClicked: footer.controller.attach()
        }
    }
}
