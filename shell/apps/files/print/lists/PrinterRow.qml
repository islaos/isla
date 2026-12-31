// One printer in the print sheet: a radio, its name, model and state reasons, and a state chip.
import QtQuick
import qs.services.state
import "../print-names.js" as PrintNames

Rectangle {
    id: printerRow

    // A printer as the core lists it: {"name", "info", "model", "state", "reasons", "accepting", "default"}.
    required property var modelData
    required property bool chosen

    signal clicked

    height: 50
    radius: 14
    color: chosen ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent")
    Accessible.role: Accessible.RadioButton
    Accessible.name: PrintNames.printerName(modelData)
    Accessible.checked: chosen

    Rectangle {
        id: radio

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 9
        color: "transparent"
        border.width: printerRow.chosen ? 5 : 1.5
        border.color: printerRow.chosen ? Theme.accent : Theme.inkFaint
    }

    Column {
        anchors.left: radio.right
        anchors.leftMargin: 12
        anchors.right: stateChip.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: PrintNames.printerName(printerRow.modelData) + (printerRow.modelData.default ? "  " + qsTrId("files.printerRow.default") : "")
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            visible: text !== ""
            text: [printerRow.modelData.model, PrintNames.reasonsText(printerRow.modelData.reasons)].filter(t => t).join(", ")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Rectangle {
        id: stateChip

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: stateLabel.implicitWidth + 18
        height: 22
        radius: 11
        color: printerRow.modelData.state === "stopped" || !printerRow.modelData.accepting ? Theme.dangerTint : Theme.fill

        Text {
            id: stateLabel

            anchors.centerIn: parent
            text: printerRow.modelData.accepting === false ? qsTrId("files.printerRow.notAcceptingJobs") : PrintNames.printerStateName(printerRow.modelData.state)
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: printerRow.modelData.state === "stopped" || printerRow.modelData.accepting === false ? Theme.danger : Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: rowMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: printerRow.clicked()
    }
}
