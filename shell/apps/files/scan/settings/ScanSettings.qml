// The scan view's left column: title with refresh and close, scanner list, options, Preview and Scan.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.scan
import qs.services.state
import qs.ui
import qs.ui.scroll

Item {
    id: settings

    required property ScanController controller

    signal closeRequested
    // Escape in the name field: hand the keys back to the view.
    signal nameEscaped

    Item {
        id: titleRow

        width: parent.width
        height: 40

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("files.scanSettings.scan")
            font.family: Theme.font
            font.pixelSize: Theme.fs(19)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            CircleButton {
                diameter: 32
                glyph: FileIcons.refresh
                label: qsTrId("files.scanSettings.lookForScannersAgain")
                onClicked: settings.controller.refresh()
            }
            CircleButton {
                diameter: 32
                glyph: FileIcons.close
                label: qsTrId("files.scanSettings.close")
                onClicked: settings.closeRequested()
            }
        }
    }

    Flickable {
        y: titleRow.height + 10
        width: parent.width
        height: parent.height - y - actions.height - 12
        contentHeight: form.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: form

            width: parent.width
            spacing: 14

            ScanLabel {
                text: qsTrId("files.scanSettings.scanner")
            }

            ScannerList {
                controller: settings.controller
            }

            ScanOptions {
                controller: settings.controller
                onNameEscaped: settings.nameEscaped()
            }
        }

        EdgeScroll {}
    }

    Row {
        id: actions

        anchors.bottom: parent.bottom
        spacing: 10

        PickButton {
            size: 38
            text: qsTrId("files.scanSettings.preview")
            available: settings.controller.caps !== null && !settings.controller.busy
            onClicked: settings.controller.start(true)
        }
        PickButton {
            size: 38
            accent: true
            glyph: FileIcons.scan
            text: settings.controller.pages.length > 0 ? qsTrId("files.scanSettings.scanPage").arg(settings.controller.pages.length + 1) : qsTrId("files.scanSettings.scan")
            available: settings.controller.caps !== null && !settings.controller.busy
            onClicked: settings.controller.start(false)
        }
    }
}
