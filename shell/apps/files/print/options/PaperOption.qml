pragma ComponentBehavior: Bound
// Print option row for the paper size: the everyday sizes as chips, every other behind "More sizes".
import QtQuick
import qs.apps.files.picker
import qs.apps.files.print
import "../print-names.js" as PrintNames

OptionRow {
    id: paperOption

    required property PrintController controller

    // The everyday sizes (and the chosen one) up front, every other size
    // behind "More sizes".
    readonly property var all: controller.options ? (controller.options.media || []) : []
    readonly property var everyday: ["iso_a4_210x297mm", "na_letter_8.5x11in", "na_legal_8.5x14in", "iso_a5_148x210mm", "om_small-photo_100x150mm", "na_index-4x6_4x6in"]
    readonly property var common: all.filter(m => everyday.includes(m) || m === controller.media)
    property bool showAll: false

    label: qsTrId("files.paperOption.paper")
    visible: all.length > 0

    Flow {
        width: paperOption.width - 110
        spacing: 4

        Repeater {
            model: paperOption.showAll || paperOption.common.length === 0 ? paperOption.all : paperOption.common

            PickChip {
                required property string modelData

                text: PrintNames.paperName(modelData)
                on: modelData === paperOption.controller.media
                onClicked: paperOption.controller.media = modelData
            }
        }

        PickChip {
            visible: paperOption.common.length > 0 && paperOption.common.length < paperOption.all.length
            outline: true
            text: paperOption.showAll ? qsTrId("files.paperOption.fewer") : qsTrId("files.paperOption.moreSizes")
            onClicked: paperOption.showAll = !paperOption.showAll
        }
    }
}
