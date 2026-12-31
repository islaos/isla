// The lyrics header: track titles beside the flying cover's spot, the timing offset, the source badge and the way back.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

// 580 x 68. The cover (44 at 20,12) is SpotifyView's flying cover, so its
// spot stays empty; titles start at x 76. Right to left from x 566: the
// back button (32), the badge ("Word by word" accent, "Synced", "Not
// synced"), the offset ("Timing +0.50 s", accent, only when set).
Item {
    id: header

    signal back

    implicitWidth: 580
    implicitHeight: 68

    readonly property string lyricsState: Spotify.lyrics.state
    readonly property string badgeText: lyricsState === "word" ? qsTrId("spotify.lyricsHeader.wordByWord") : lyricsState === "synced" ? qsTrId("spotify.lyricsHeader.synced") : lyricsState === "plain" ? qsTrId("spotify.lyricsHeader.notSynced") : ""

    Column {
        x: 76
        anchors.verticalCenter: parent.verticalCenter
        width: right.x - 8 - x

        Text {
            width: parent.width
            text: Spotify.track ? Spotify.track.title : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            lineHeight: Math.round(19 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: Spotify.track ? Spotify.track.artists : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            lineHeight: Math.round(17 * Theme.text)
            lineHeightMode: Text.FixedHeight
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: right

        x: 566 - width
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: opacity > 0.01
            opacity: Spotify.lyricsOffsetMs !== 0 ? 1 : 0
            text: qsTrId("spotify.lyricsHeader.timingS").arg((Spotify.lyricsOffsetMs > 0 ? "+" : "") + Number(Spotify.lyricsOffsetMs / 1000).toLocaleString(Qt.locale(qsTrId("spotify.lyricsHeader.en")), "f", 2))
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.accent
            renderType: Theme.textRendering

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }
        }

        Badge {
            anchors.verticalCenter: parent.verticalCenter
            visible: header.badgeText !== ""
            text: header.badgeText
            accent: header.lyricsState === "word"
        }

        Item {
            width: 32
            height: 32
            Accessible.role: Accessible.Button
            Accessible.name: qsTrId("spotify.lyricsHeader.backToThePlayerEsc")

            Rectangle {
                anchors.fill: parent
                radius: 16
                // Rest: the hover fill at alpha 0, so its fade keeps the
                // colour (ui/motion/HoverFill).
                color: back.pressed ? Theme.fillPress : back.containsMouse ? Theme.fillHover : Qt.alpha(Theme.fillHover, 0)
                scale: back.pressed ? 0.92 : 1

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutBack
                    }
                }
            }

            Glyph {
                anchors.centerIn: parent
                size: 14
                text: Icons.lyricsBack
                color: back.containsMouse ? Theme.ink : Theme.inkDim
            }

            MouseArea {
                id: back

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: header.back()
            }
        }
    }
}
