// Where removed and changed files go: the dated Older versions folder.
import QtQuick
import qs.services.state
import qs.apps.files
import qs.apps.files.widgets
import qs.ui

Row {
    spacing: 10

    Glyph {
        text: FileIcons.check
        size: 16
        color: Theme.accent
    }
    Column {
        width: parent.width - 26
        spacing: 2

        Text {
            text: qsTrId("files.mirrorKept.removedFilesGoTo").arg("Older versions/" + Qt.formatDate(new Date(), "yyyy-MM-dd")) // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        MirrorLine {
            font.pixelSize: Theme.fs(12)
            text: qsTrId("files.mirrorKept.changedFilesAreKeptThere")
        }
    }
}
