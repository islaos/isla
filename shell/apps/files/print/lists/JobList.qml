pragma ComponentBehavior: Bound
// The jobs the print sheet started, each followed until it ends.
import QtQuick
import qs.apps.files.print

Column {
    id: list

    required property PrintController controller

    spacing: 6

    Repeater {
        model: list.controller.jobs

        JobRow {
            id: row

            width: list.width
            onCancelClicked: list.controller.cancelJob(row.modelData.job)
        }
    }
}
