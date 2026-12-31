// The print sheet's options for the chosen printer: copies, pages, color, sides, paper and quality.
import QtQuick
import qs.apps.files.print
import "../print-names.js" as PrintNames

Column {
    id: optionsColumn

    required property PrintController controller

    // The page range field gave the keyboard back (Enter or Esc).
    signal editingFinished

    spacing: 12
    visible: controller.options !== null
    opacity: controller.loadingOptions ? 0.5 : 1

    PrintSection {
        title: qsTr("Options")
    }

    CopiesOption {
        controller: optionsColumn.controller
    }

    PagesOption {
        controller: optionsColumn.controller
        onEditingFinished: optionsColumn.editingFinished()
    }

    OptionRow {
        label: qsTr("Color")
        visible: optionsColumn.controller.options !== null && (optionsColumn.controller.options.colors || []).length > 0

        PrintSegmented {
            options: optionsColumn.controller.options ? (optionsColumn.controller.options.colors || []).map(c => ({
                        "value": c,
                        "label": PrintNames.colorName(c)
                    })) : []
            value: optionsColumn.controller.color
            onPicked: value => optionsColumn.controller.color = value
        }
    }

    OptionRow {
        label: qsTr("Sides")
        visible: optionsColumn.controller.options !== null && (optionsColumn.controller.options.sides || []).length > 1

        PrintSegmented {
            options: optionsColumn.controller.options ? (optionsColumn.controller.options.sides || []).map(s => ({
                        "value": s,
                        "label": PrintNames.sidesName(s)
                    })) : []
            value: optionsColumn.controller.sides
            onPicked: value => optionsColumn.controller.sides = value
        }
    }

    PaperOption {
        controller: optionsColumn.controller
    }

    OptionRow {
        label: qsTr("Quality")
        visible: optionsColumn.controller.options !== null && (optionsColumn.controller.options.qualities || []).length > 1

        PrintSegmented {
            options: optionsColumn.controller.options ? (optionsColumn.controller.options.qualities || []).map(q => ({
                        "value": q,
                        "label": PrintNames.qualityName(q)
                    })) : []
            value: optionsColumn.controller.quality
            onPicked: value => optionsColumn.controller.quality = value
        }
    }
}
