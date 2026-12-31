// Print option row for the number of copies: minus, the count, plus.
import QtQuick
import qs.apps.files
import qs.apps.files.print
import qs.services.state
import qs.ui

OptionRow {
    id: copiesOption

    required property PrintController controller

    label: qsTrId("files.copiesOption.copies")

    Row {
        spacing: 10

        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 30
            glyph: FileIcons.minus
            label: qsTrId("files.copiesOption.fewerCopies")
            opacity: copiesOption.controller.copies > 1 ? 1 : 0.4
            onClicked: copiesOption.controller.copies = Math.max(1, copiesOption.controller.copies - 1)
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            horizontalAlignment: Text.AlignHCenter
            text: copiesOption.controller.copies
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        CircleButton {
            anchors.verticalCenter: parent.verticalCenter
            diameter: 30
            glyph: FileIcons.plus
            label: qsTrId("files.copiesOption.moreCopies")
            opacity: copiesOption.controller.copies < copiesOption.controller.maxCopies ? 1 : 0.4
            onClicked: copiesOption.controller.copies = Math.min(copiesOption.controller.maxCopies, copiesOption.controller.copies + 1)
        }
    }
}
