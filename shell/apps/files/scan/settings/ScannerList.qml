pragma ComponentBehavior: Bound
// The scanners found on the network to pick from, or a note while looking or when none is found.
import QtQuick
import qs.apps.files.picker
import qs.apps.files.scan
import qs.services.state

Column {
    id: list

    required property ScanController controller

    width: parent.width
    spacing: 4

    Repeater {
        model: list.controller.scanners

        ScannerRow {
            currentUrl: list.controller.url
            onPicked: url => list.controller.choose(url)
        }
    }

    Row {
        visible: list.controller.searching || list.controller.scanners.length === 0
        height: 40
        spacing: 10

        PickSpinner {
            anchors.verticalCenter: parent.verticalCenter
            visible: list.controller.searching
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: list.controller.searching ? qsTrId("files.scannerList.lookingForScanners") : qsTrId("files.scannerList.noScannerFoundOnThe")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
