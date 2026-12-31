// A Workshop tile's face: the preview cropped to 14 px corners, a dark fade under the title, the subscribed check and the loading bar.
import QtQuick
import Quickshell.Widgets
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.ui
import "../../apps/files/core/format.js" as Format

ClippingRectangle {
    id: face

    property string path
    property string title
    property bool broken: false
    property bool subscribed: false

    radius: 14
    color: Theme.raised

    Image {
        id: thumb

        anchors.fill: parent
        source: face.path !== "" ? Format.fileUrl(face.path) : ""
        sourceSize: Qt.size(Math.ceil(face.width * Theme.ui * Screen.devicePixelRatio), Math.ceil(face.height * Theme.ui * Screen.devicePixelRatio))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
    }

    Glyph {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -8
        visible: face.broken || thumb.status === Image.Error
        size: 20
        color: Theme.inkFaint
        text: Theme.glyph.image
    }

    ThumbFade {
        visible: thumb.status === Image.Ready
    }

    Text {
        x: 8
        width: parent.width - 16
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        visible: thumb.status === Image.Ready || face.broken || thumb.status === Image.Error
        elide: Text.ElideRight
        text: face.title
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: thumb.status === Image.Ready ? "white" : Theme.inkDim
        style: thumb.status === Image.Ready ? Text.Raised : Text.Normal
        styleColor: Qt.alpha(Theme.scrim, 0.35)
        renderType: Theme.textRendering
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 8
        width: 20
        height: 20
        radius: 10
        visible: face.subscribed
        color: thumb.status === Image.Ready ? Qt.alpha(Theme.scrim, 0.42) : Theme.fill

        Glyph {
            anchors.centerIn: parent
            size: 13
            color: thumb.status === Image.Ready ? "white" : Theme.inkDim
            text: Theme.glyph.check
        }
    }

    LoadingBar {
        x: 12
        width: parent.width - 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        label: qsTrId("workshop.workshopThumb.loading")
        visible: thumb.status !== Image.Ready && thumb.status !== Image.Error && !face.broken
    }
}
