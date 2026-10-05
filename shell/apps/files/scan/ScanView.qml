// Scan view: finds eSCL scanners, previews and scans pages, saves them as a PDF or images.
import QtQuick
import qs.apps.files
import qs.apps.files.scan.settings
import qs.apps.files.scan.stage

// Scan: fills the Desk's content area. Settings on the left; on the right
// the glass: a quick low resolution Preview, then every scanned page of the
// session, saved together as one PDF (or one image per page) into
// `folder`. State and requests live in ScanController.
Item {
    id: scan

    property string folder: Files.home + "/Documents"

    signal openFolder(string path)
    signal closed

    function close() {
        if (scanController.session !== 0)
            scanController.discard();
        closed();
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            close();
            return true;
        }
        return false;
    }

    Keys.onPressed: event => {
        event.accepted = scan.handleKey(event);
    }

    ScanController {
        id: scanController

        folder: scan.folder
    }

    ScanSettings {
        id: settings

        x: 20
        y: 16
        width: Math.min(320, Math.round(scan.width * 0.36))
        height: parent.height - 32
        controller: scanController
        onCloseRequested: scan.close()
        onNameEscaped: scan.forceActiveFocus()
    }

    Item {
        id: stage

        anchors.left: settings.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 16
        height: parent.height - 32

        ScanGlass {
            width: parent.width
            height: parent.height - tray.height - 12
            controller: scanController
        }

        ScanTray {
            id: tray

            anchors.bottom: parent.bottom
            width: parent.width
            height: 96
            controller: scanController
            onOpenFolder: path => scan.openFolder(path)
        }
    }
}
