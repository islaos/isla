pragma ComponentBehavior: Bound

// One recipient as a chip: the person's picture, name and a remove button.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "../../mail-format.js" as F
import "../../kit/glyphs.js" as G

// The delegate of RecipientField's chips.
Rectangle {
    id: chip

    required property var modelData

    // The chip's X was pressed.
    signal removeWanted

    width: chipRow.implicitWidth + 6
    height: 28
    radius: 14
    color: Theme.fillHover

    Row {
        id: chipRow

        x: 3
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Avatar {
            anchors.verticalCenter: parent.verticalCenter
            size: 22
            person: chip.modelData
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: F.name(chip.modelData)
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12.5)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 22
            dim: true
            glyph: G.close
            glyphSize: 12
            label: qsTrId("mail.recipientChip.remove").arg(F.name(chip.modelData))
            onClicked: chip.removeWanted()
        }
    }
}
