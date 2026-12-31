// Print option row for the pages: all or a range typed as "1-3, 5", with a hint while it is invalid.
import QtQuick
import qs.apps.files.print
import qs.services.state

OptionRow {
    id: pagesOption

    required property PrintController controller

    // The range field gave the keyboard back (Enter or Esc).
    signal editingFinished

    label: qsTrId("files.pagesOption.pages")

    Row {
        spacing: 10

        PrintSegmented {
            anchors.verticalCenter: parent.verticalCenter
            available: pagesOption.controller.options === null || pagesOption.controller.options.pageRanges !== false
            options: [
                {
                    "value": true,
                    "label": qsTrId("files.pagesOption.all")
                },
                {
                    "value": false,
                    "label": qsTrId("files.pagesOption.range")
                }
            ]
            value: pagesOption.controller.allPages
            onPicked: value => {
                pagesOption.controller.allPages = value;
                if (!value)
                    rangeInput.forceActiveFocus();
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: !pagesOption.controller.allPages
            width: 150
            height: 30
            radius: 15
            color: Theme.fill
            border.width: pagesOption.controller.pagesValid || pagesOption.controller.pages === "" ? (rangeInput.activeFocus ? 1 : 0) : 1.5
            border.color: pagesOption.controller.pagesValid || pagesOption.controller.pages === "" ? Theme.inkFaint : Theme.danger

            TextInput {
                id: rangeInput

                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                text: pagesOption.controller.pages
                onTextEdited: pagesOption.controller.pages = text
                onAccepted: pagesOption.editingFinished()
                clip: true
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                selectionColor: Theme.accentTint2
                selectedTextColor: Theme.ink
                renderType: Theme.textRendering
                Keys.onEscapePressed: pagesOption.editingFinished()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: rangeInput.text === ""
                    text: "e.g. 1-3, 5"
                    font: rangeInput.font
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !pagesOption.controller.allPages && pagesOption.controller.pages !== "" && !pagesOption.controller.pagesValid
            text: qsTrId("files.pagesOption.usePageNumbersLike1")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.danger
            renderType: Theme.textRendering
        }
    }
}
