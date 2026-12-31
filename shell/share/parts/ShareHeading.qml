// The share picker's heading: "Share your screen" and who asks, each line centered in its CSS line box.
import QtQuick
import qs.services.state
import qs.ui

Reveal {
    property string detail: ""

    x: 22
    y: 20
    width: 716
    height: 47.9
    fromScale: 0.97

    Text {
        width: parent.width
        height: 26.1
        verticalAlignment: Text.AlignVCenter
        text: qsTrId("share.shareHeading.shareYourScreen")
        font.family: Theme.font
        font.pixelSize: Theme.fs(18)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        y: 29.1
        width: parent.width
        height: 18.85
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: parent.detail
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
