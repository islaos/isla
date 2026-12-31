// The head of the device drawer: "Play on" and the Spotify Connect label.
import QtQuick
import qs.services.state
import qs.ui

Item {
    height: 32

    Text {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("spotify.drawerHead.playOn")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: "Spotify Connect" // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
