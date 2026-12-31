// The drawer's note when no Connect device is online: what to start to get one.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

Item {
    height: 76

    Rectangle {
        id: disc

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: Theme.dangerTint

        Glyph {
            anchors.centerIn: parent
            size: 17
            color: Theme.danger
            text: Icons.speakerOff
        }
    }

    Column {
        x: disc.x + disc.width + 12
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 8

        Text {
            width: parent.width
            text: qsTr("No devices online")
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: qsTr("Start spotifyd, or open Spotify on a phone or speaker.")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
