// Setup card row shown while the browser sign-in runs: spinner, label and the local port the helper listens on.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Item {
    height: 24

    Spinner {
        anchors.verticalCenter: parent.verticalCenter
        size: 18
    }
    Text {
        x: 28
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("spotify.setupWaiting.waitingForSpotify")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: qsTrId("spotify.setupWaiting.listeningOn").arg("127.0.0.1:" + Spotify.redirectPort)
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
