// The bar over a message whose remote images were held back (they tell the sender it was opened), with Show images.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "../../kit/glyphs.js" as G

Rectangle {
    id: bar

    signal showWanted

    height: 40
    radius: 14
    color: Theme.fill

    Glyph {
        id: icon

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        text: G.imageOff
        size: 16
        color: Theme.inkDim
    }
    Text {
        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: button.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("mail.imagesBar.remoteImagesAreHidden")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12.5)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    PillButton {
        id: button

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        small: true
        glyph: G.image
        text: qsTrId("mail.imagesBar.showImages")
        onClicked: bar.showWanted()
    }
}
