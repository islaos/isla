pragma ComponentBehavior: Bound

// The new song in the pill: cover, title and artist, the wave (or the media key just pressed) and the ring of its 3 s.
import QtQuick
import qs.apps.spotify.kit
import qs.glances.notification
import qs.services.state
import qs.services.system
import qs.ui

// SPEC 5 Track: 56 / 26, padding 0 16 0 10, gap 12: the cover 36, the
// title 14 bold over the artist 12 dim (plus the Connect device in accent
// when it plays elsewhere), the wave, or a badge of the media key pressed,
// then the 18 px ring. About 214 wide and up. Spotify polls while it is on
// screen, so the song and device are current. Dev fakes pass `data`.
TempRow {
    id: row

    readonly property var fake: entry ? entry.data : null
    readonly property string title: fake ? fake.title : Media.title
    readonly property string artist: fake ? fake.artist : Media.artist

    implicitWidth: 10 + line.implicitWidth + 16

    ActiveHold {
        when: row.settled
    }

    Row {
        id: line

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Artwork {
            anchors.verticalCenter: parent.verticalCenter
            size: 36
            radius: 10
            source: row.fake ? (row.fake.art ?? "") : Media.art
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: Math.min(implicitWidth, 260)
                elide: Text.ElideRight
                text: row.title
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }

            Row {
                spacing: 6

                Text {
                    width: Math.min(implicitWidth, 200)
                    elide: Text.ElideRight
                    text: row.artist
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }

                Text {
                    visible: !row.fake && Media.remote
                    width: Math.min(implicitWidth, 150)
                    elide: Text.ElideRight
                    // Material Design cast-connected, then the device.
                    text: String.fromCodePoint(0xF0119) + " " + Media.deviceName
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.accent
                    renderType: Theme.textRendering
                }
            }
        }

        // Mock .f-peek .i-wave: 2 px more before the wave.
        Item {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.fake || Media.keyBadge === ""
            implicitWidth: wave.implicitWidth + 2
            implicitHeight: wave.implicitHeight

            Waveform {
                id: wave

                x: 2
                playing: (row.fake !== null || Media.playing) && row.visible
            }
        }

        KeyBadge {
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.fake && Media.keyBadge !== ""
            key: Media.keyBadge
        }

        LifeRing {
            anchors.verticalCenter: parent.verticalCenter
            value: row.remaining
            drainMs: row.drainMs
        }
    }

    // The media key just pressed, on a 24 px disc in place of the wave;
    // it pops (260 ms OutBack from 0.6) on every new key.
    component KeyBadge: Rectangle {
        id: badge

        property string key

        width: 24
        height: 24
        radius: 12
        color: Theme.fillHover

        onKeyChanged: if (key !== "" && !Theme.reducedMotion)
            pop.restart()

        NumberAnimation {
            id: pop

            target: badge
            property: "scale"
            from: 0.6
            to: 1
            duration: 260
            easing.type: Easing.OutBack
        }

        Glyph {
            anchors.centerIn: parent
            size: 13
            text: badge.key === "next" ? Theme.glyph.next : badge.key === "previous" ? Theme.glyph.previous : badge.key === "play" ? Theme.glyph.play : Theme.glyph.pause
        }
    }
}
