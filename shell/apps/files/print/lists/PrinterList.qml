pragma ComponentBehavior: Bound
// The print sheet's printer choice: one row per CUPS printer, or a note while looking or when there is none.
import QtQuick
import qs.apps.files.picker
import qs.apps.files.print
import qs.services.state

Column {
    id: list

    required property PrintController controller

    spacing: 4

    Repeater {
        model: list.controller.printers

        PrinterRow {
            id: row

            width: list.width
            chosen: row.modelData.name === list.controller.printer
            onClicked: list.controller.choosePrinter(row.modelData.name)
        }
    }

    Row {
        visible: list.controller.loadingPrinters || list.controller.printers.length === 0
        height: 40
        spacing: 10

        PickSpinner {
            anchors.verticalCenter: parent.verticalCenter
            visible: list.controller.loadingPrinters
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: list.controller.loadingPrinters ? qsTrId("files.printerList.lookingForPrinters") : qsTrId("files.printerList.noPrintersAddOneIn")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
