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
            label: qsTrId("files.trayFooter.move")
        }
        PickHint {
            factor: footer.factor
            keys: ["Space"] // i18n: not text
            label: qsTrId("files.trayFooter.select")
        }
        PickHint {
            factor: footer.factor
            keys: ["P"]
            label: qsTrId("files.trayFooter.preview")
        }
        PickHint {
            factor: footer.factor
            keys: ["Up"] // i18n: not text
            label: qsTrId("files.trayFooter.back")
            visible: footer.controller.stack.length > 0
        }
        PickHint {
            factor: footer.factor
            keys: ["Tab"] // i18n: not text
            label: qsTrId("files.trayFooter.places")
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
            label: qsTrId("files.trayFooter.cancel")
        }

        PickButton {
            size: Math.round(40 * footer.factor)
            accent: true
            glyph: FileIcons.attach
            text: footer.controller.selected.length > 0 ? qsTrId("files.trayFooter.attach").arg(footer.controller.selected.length) : qsTrId("files.trayFooter.attach2")
            available: footer.controller.selected.length > 0 || (footer.controller.entries[footer.controller.cursor] !== undefined && !footer.controller.entries[footer.controller.cursor].dir)
            onClicked: footer.controller.attach()
        }
    }
}
