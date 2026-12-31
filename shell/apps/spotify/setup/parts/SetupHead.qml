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
            text: root.stage === "unconfigured" ? qsTrId("spotify.setupHead.setUpSpotify") : root.stage === "authorizing" ? qsTrId("spotify.setupHead.finishInYourBrowser") : qsTrId("spotify.setupHead.connectSpotify")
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
        text: root.stage === "unconfigured" ? qsTrId("spotify.setupHead.islaTalksToSpotifyThrough") : root.stage === "authorizing" ? qsTrId("spotify.setupHead.approveIslaOnTheSpotify") : qsTrId("spotify.setupHead.signInOnceInYour")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
