// The scan tray's outcome line: where the saved scan went with a way there, or the error.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.scan
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

Row {
    id: result

    required property ScanController controller

    signal openFolder(string path)

    spacing: 12

    Glyph {
        id: savedGlyph

        anchors.verticalCenter: parent.verticalCenter
        text: result.controller.error !== "" ? FileIcons.info : FileIcons.check
        color: result.controller.error !== "" ? Theme.danger : Theme.accent
        size: 22
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - savedGlyph.width - openButton.width - 24
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        elide: Text.ElideMiddle
        text: result.controller.error !== "" ? result.controller.error : (result.controller.saved.length === 1 ? qsTrId("files.scanResult.saved").arg(Files.tilde(result.controller.saved[0])) : qsTrId("files.scanResult.savedNPageSInto", result.controller.saved.length).arg(Files.tilde(result.controller.folder)))
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: result.controller.error !== "" ? Theme.danger : Theme.ink
        renderType: Theme.textRendering
        // Demo mode: where the scan went, outside ~/Demo.
        layer.enabled: !Demo.reveals(result.controller.folder)
        layer.effect: DemoBlur {}
    }
    PickButton {
        id: openButton

        anchors.verticalCenter: parent.verticalCenter
        visible: result.controller.error === "" && result.controller.saved.length > 0
        size: 32
        glyph: FileIcons.folderOpen
        text: qsTrId("files.scanResult.openFolder")
        onClicked: result.openFolder(Files.parentOf(result.controller.saved[0]))
    }
}
