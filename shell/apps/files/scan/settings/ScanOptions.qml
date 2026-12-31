// The scan settings once a scanner's caps are known: resolution, color, format, name and target folder.
import QtQuick
import qs.apps.files
import qs.apps.files.print
import qs.apps.files.scan
import qs.services.state
import qs.ui
import "scan-choices.js" as ScanChoices

Column {
    id: form

    required property ScanController controller

    // Escape in the name field: hand the keys back to the view.
    signal nameEscaped

    width: parent.width
    spacing: 14
    visible: form.controller.caps !== null
    enabled: !form.controller.busy

    ScanLabel {
        text: qsTrId("files.scanOptions.resolutionDpi")
    }
    PrintSegmented {
        options: ScanChoices.resolutionOptions(form.controller.caps, form.controller.resolution)
        value: form.controller.resolution
        onPicked: value => form.controller.resolution = value
    }

    ScanLabel {
        text: qsTrId("files.scanOptions.color")
    }
    PrintSegmented {
        options: ScanChoices.colorOptions(form.controller.caps)
        value: form.controller.color
        onPicked: value => form.controller.color = value
    }

    ScanLabel {
        text: qsTrId("files.scanOptions.saveAs")
    }
    PrintSegmented {
        options: ScanChoices.formatOptions()
        value: form.controller.format
        onPicked: value => form.controller.format = value
    }

    ScanLabel {
        text: qsTrId("files.scanOptions.name")
    }
    Rectangle {
        width: parent.width
        height: 34
        radius: 17
        color: Theme.fill
        border.width: nameInput.activeFocus ? 1 : 0
        border.color: Theme.inkFaint

        TextInput {
            id: nameInput

            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            text: form.controller.name
            onTextEdited: form.controller.name = text
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            renderType: Theme.textRendering
            Keys.onEscapePressed: form.nameEscaped()
        }
    }

    ScanLabel {
        text: qsTrId("files.scanOptions.into")
    }
    Row {
        width: parent.width
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: FileIcons.kinds.folder
            color: FileIcons.tints.folder
            size: 17
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 25
            elide: Text.ElideMiddle
            text: Files.tilde(form.controller.folder)
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
}
