// Setup card heading: the stage title with the Spotify glyph, and one sentence of direction.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.ui
import qs.services.state

Column {
    id: root

    property string stage: ""

    spacing: 12

    Row {
        height: 26
        spacing: 10

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 22
            color: Theme.accent
            text: Icons.spotify
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.stage === "unconfigured" ? "Set up Spotify"
                : root.stage === "authorizing" ? "Finish in your browser"
                : "Connect Spotify"
            font.family: Theme.font
            font.pixelSize: Theme.fs(17)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        lineHeight: Math.round(18 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: root.stage === "unconfigured" ? "Isla talks to Spotify through an app of your own. Three steps, once."
            : root.stage === "authorizing" ? "Approve Isla on the Spotify page that just opened. This card moves on by itself."
            : "Sign in once in your browser. Isla stays signed in after that."
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
