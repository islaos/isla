// The Info panel's head: "Info" 15 bold with Close, 32 tall.
import QtQuick
import qs.apps.viewer.parts
import qs.services.state

Item {
    id: head

    required property var frame

    x: 16
    y: 16
    width: parent.width - 32
    height: 32

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("viewer.infoHead.info")
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    ViewerButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        glyph: Theme.glyph.close
        quiet: true
        tipTitle: qsTrId("viewer.infoHead.closeInfo")
        tipKey: "I"
        tips: head.frame.tips
        onClicked: head.frame.infoOpen = false
    }
}
