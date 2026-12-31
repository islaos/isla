// One started print job: a spinner or end mark, the file and job number, its state, and Cancel while it runs.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import "../print-names.js" as PrintNames

Rectangle {
    id: jobRow

    // A job as PrintController.jobs holds it.
    required property var modelData
    readonly property string jobState: modelData.state
    readonly property bool failed: jobState === "aborted" || jobState === "stopped"
    readonly property string reasons: modelData.error !== "" ? modelData.error : PrintNames.reasonsText(modelData.reasons)

    signal cancelClicked

    height: 52
    radius: 14
    color: Theme.fill

    PickSpinner {
        id: jobSpinner

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: !PrintNames.ended(jobRow.jobState) && jobRow.jobState !== "held"
        size: 18
    }

    Glyph {
        anchors.centerIn: jobSpinner
        visible: !jobSpinner.visible
        text: jobRow.jobState === "completed" ? FileIcons.check : (jobRow.jobState === "held" ? FileIcons.pause : FileIcons.close)
        color: jobRow.failed ? Theme.danger : (jobRow.jobState === "completed" ? Theme.accent : Theme.inkDim)
        size: 18
    }

    Column {
        anchors.left: jobSpinner.right
        anchors.leftMargin: 12
        anchors.right: cancelButton.visible ? cancelButton.left : parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            elide: Text.ElideMiddle
            text: jobRow.modelData.name + (jobRow.modelData.job > 0 ? "  #" + jobRow.modelData.job : "")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            layer.enabled: !Demo.reveals(jobRow.modelData.path)
            layer.effect: DemoBlur {}
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: PrintNames.stateName(jobRow.jobState) + (jobRow.reasons !== "" ? ": " + jobRow.reasons : "")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: jobRow.failed ? Theme.danger : Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    PickButton {
        id: cancelButton

        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: jobRow.modelData.job > 0 && !PrintNames.ended(jobRow.jobState)
        size: 30
        text: qsTrId("files.jobRow.cancelJob")
        onClicked: jobRow.cancelClicked()
    }
}
