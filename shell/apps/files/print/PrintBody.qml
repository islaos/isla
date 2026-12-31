// Print sheet body: the scrolling sections for printer, options, files and jobs.
import QtQuick
import qs.apps.files.print.lists
import qs.apps.files.print.options
import qs.ui.scroll

Flickable {
    id: body

    required property PrintController controller

    // The page range field gave the keyboard back (Enter or Esc).
    signal editingFinished

    // The jobs list is the last section: bring it into view.
    function showEnd() {
        contentY = Math.max(0, contentHeight - height);
    }

    contentHeight: content.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    Column {
        id: content

        x: 20
        width: body.width - 40
        spacing: 16

        PrintSection {
            title: qsTrId("files.printBody.printer")
        }

        PrinterList {
            width: parent.width
            controller: body.controller
        }

        PrintOptions {
            width: parent.width
            controller: body.controller
            onEditingFinished: body.editingFinished()
        }

        PrintSection {
            title: body.controller.files.length === 1 ? qsTrId("files.printBody.file") : qsTrId("files.printBody.nFileS", body.controller.files.length)
        }

        FileList {
            width: parent.width
            files: body.controller.files
        }

        PrintSection {
            visible: body.controller.jobs.length > 0
            title: qsTrId("files.printBody.jobs")
        }

        JobList {
            width: parent.width
            visible: body.controller.jobs.length > 0
            controller: body.controller
        }

        Item {
            width: 1
            height: 4
        }
    }

    EdgeScroll {}
}
