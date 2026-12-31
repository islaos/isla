pragma ComponentBehavior: Bound
// The scan view's bottom bar: the session's page strip or the outcome, the error, Discard and Save.
import QtQuick
import qs.apps.files.picker
import qs.apps.files.scan
import qs.services.state

Item {
    id: tray

    required property ScanController controller

    signal openFolder(string path)

    // The session's pages; a click shows one large.
    ListView {
        id: pageStrip

        anchors.left: parent.left
        anchors.right: trayActions.left
        anchors.rightMargin: 14
        height: parent.height
        orientation: ListView.Horizontal
        spacing: 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: tray.controller.pages
        visible: tray.controller.pages.length > 0

        delegate: PageTile {
            id: tile

            shown: tile.index === tray.controller.shownPage
            onPicked: page => tray.controller.shownPage = page
        }
    }

    // Saved: where it went, and a way there.
    ScanResult {
        anchors.verticalCenter: parent.verticalCenter
        visible: tray.controller.pages.length === 0 && (tray.controller.saved.length > 0 || tray.controller.error !== "")
        width: parent.width - trayActions.width - 14
        controller: tray.controller
        onOpenFolder: path => tray.openFolder(path)
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: tray.controller.pages.length > 0 && tray.controller.error !== ""
        anchors.right: trayActions.left
        anchors.rightMargin: 14
        text: tray.controller.error
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.danger
        renderType: Theme.textRendering
    }

    Row {
        id: trayActions

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        PickButton {
            size: 38
            text: qsTrId("files.scanTray.discard")
            visible: tray.controller.pages.length > 0
            available: !tray.controller.busy
            onClicked: tray.controller.discard()
        }
        PickButton {
            size: 38
            accent: true
            text: tray.controller.pages.length > 1 && tray.controller.format === "pdf" ? qsTrId("files.scanTray.saveNPageS", tray.controller.pages.length) : qsTrId("files.scanTray.save")
            visible: tray.controller.pages.length > 0
            available: !tray.controller.busy
            onClicked: tray.controller.save()
        }
    }
}
