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
            text: "No devices online"
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
            lineHeight: 18
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Text.NativeRendering
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Start spotifyd, or open Spotify on a phone or speaker."
            font.family: Theme.font
            font.pixelSize: 13
            lineHeight: 16
            lineHeightMode: Text.FixedHeight
            color: Theme.inkDim
            renderType: Text.NativeRendering
        }
    }
}
