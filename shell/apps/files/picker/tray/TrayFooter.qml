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
            keys: ["Left", "Right"]
            label: "Move"
        }
        PickHint {
            factor: footer.factor
            keys: ["Space"]
            label: "Select"
        }
        PickHint {
            factor: footer.factor
            keys: ["P"]
            label: "Preview"
        }
        PickHint {
            factor: footer.factor
            keys: ["Up"]
            label: "Back"
            visible: footer.controller.stack.length > 0
        }
        PickHint {
            factor: footer.factor
            keys: ["Tab"]
            label: "Places"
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
            keys: ["Esc"]
            label: "Cancel"
        }

        PickButton {
            size: Math.round(40 * footer.factor)
            accent: true
            glyph: FileIcons.attach
            text: footer.controller.selected.length > 0 ? "Attach " + footer.controller.selected.length : "Attach"
            available: footer.controller.selected.length > 0 || (footer.controller.entries[footer.controller.cursor] !== undefined && !footer.controller.entries[footer.controller.cursor].dir)
            onClicked: footer.controller.attach()
        }
    }
}
