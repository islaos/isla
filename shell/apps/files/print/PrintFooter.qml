// Print sheet footer: the error or hold note, then Close and Print.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.services.state

Item {
    id: footer

    required property PrintController controller

    signal closeClicked

    height: 64

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.right: buttons.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: footer.controller.error !== "" ? footer.controller.error : (footer.controller.hold ? qsTrId("files.printFooter.jobsAreHeldInThe") : "")
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: footer.controller.error !== "" ? Theme.danger : Theme.inkFaint
        renderType: Theme.textRendering
    }

    Row {
        id: buttons

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        PickButton {
            size: 38
            text: qsTrId("files.printFooter.close")
            onClicked: footer.closeClicked()
        }

        PickButton {
            size: 38
            accent: true
            glyph: FileIcons.printer
            text: footer.controller.files.length > 1 ? qsTrId("files.printFooter.print").arg(footer.controller.files.length) : qsTrId("files.printFooter.print2")
            available: footer.controller.canPrint
            onClicked: footer.controller.submit()
        }
    }
}
