// Free account: the card that takes the lyric strip and position row's place, saying playback needs Premium.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// 540 x 58, radius 16, raised: a crown in a 34 px accent tint disc,
// then two lines (700 13.5/18 ink, 400 12.5/16 ink dim).
Rectangle {
    implicitWidth: 540
    implicitHeight: 58
    radius: 16
    color: Theme.raised
    Accessible.role: Accessible.StaticText
    Accessible.name: qsTrId("spotify.premiumCard.playingFromIslaNeedsSpotify")

    Rectangle {
        id: disc

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 17
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 17
            color: Theme.accent
            text: Icons.crown
        }
    }

    Column {
        x: disc.x + disc.width + 12
        width: parent.width - x - 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            height: 18
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: qsTrId("spotify.premiumCard.playingFromIslaNeedsSpotifyPremium")
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            height: 16
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: qsTrId("spotify.premiumCard.browsingAndLyricsStillWork")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
