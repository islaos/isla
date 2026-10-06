pragma ComponentBehavior: Bound

// Track change activity: the new song pushed in from the side, with the device when it plays elsewhere.
import QtQuick
import QtQuick.Effects
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.services.system
import qs.ui

// A new song (or a media key): the pill grows to 400 x 56 while the cover,
// title and artist slide in from the right like the next page of the
// gestures model's carousel (0.36/0.8 spring, the pager's slide, shrink,
// blur and fade), then slide back out the same way. While Spotify plays on
// another Connect device the artist line gains "on <device>" with the cast
// glyph; a media key swaps the equalizer for a badge of the key. Spotify
// polls while the announcement is up, so its song and device are current.
Activity {
    id: peek

    required property string screenName

    readonly property bool announced: Osd.kind === "track" && Osd.screen === screenName
    // 0 waiting off to the right, 1 in place; snaps under reduced motion,
    // where `fade` crossfades in place instead.
    readonly property real k: Theme.reducedMotion ? fade : push.value
    property real fade: shown ? 1 : 0
    readonly property real away: Math.min(1, Math.abs(1 - k))

    name: "track"
    priority: 30
    wanted: announced && Media.active
    radius: 26
    implicitWidth: 400
    implicitHeight: 56

    Behavior on fade {
        enabled: Theme.reducedMotion

        NumberAnimation {
            duration: 120
        }
    }

    ActiveHold {
        when: peek.announced
    }

    Spring {
        id: push

        target: peek.shown ? 1 : 0
        response: 0.36
        dampingFraction: 0.8
        epsilon: 0.001
    }

    Item {
        id: page

        anchors.fill: parent
        visible: peek.k > 0.001
        opacity: Math.max(0, Math.min(1, peek.k))
        transform: [
            Scale {
                origin.x: page.width / 2
                origin.y: page.height / 2
                xScale: 1 - peek.away * 0.1
                yScale: 1 - peek.away * 0.1
            },
            Translate {
                x: (1 - peek.k) * page.width * 0.6
            }
        ]

        layer.enabled: !Theme.reducedMotion && peek.away > 0.2
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 12
            blur: Math.min(1, (peek.away - 0.2) * 7 / 6)
        }

        Artwork {
            id: art

            x: 10
            anchors.verticalCenter: parent.verticalCenter
            size: 40
            radius: 9
            source: Media.art
        }

        Column {
            x: art.x + art.width + 12
            anchors.verticalCenter: parent.verticalCenter
            width: tail.x - x - 12
            spacing: 2

            Text {
                width: parent.width
                height: 18
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: Media.title
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }

            Row {
                id: subline

                width: parent.width
                height: 16
                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, subline.width - (device.visible ? device.width + subline.spacing : 0))
                    elide: Text.ElideRight
                    text: Media.artist
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }

                Row {
                    id: device

                    anchors.verticalCenter: parent.verticalCenter
                    visible: Media.remote
                    spacing: 4

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 12
                        color: Theme.accent
                        // Material Design cast-connected.
                        text: String.fromCodePoint(0xF0119)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, 150)
                        elide: Text.ElideRight
                        text: Media.deviceName
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.accent
                        renderType: Text.NativeRendering
                    }
                }
            }
        }

        Row {
            id: tail

            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.liked && Media.keyBadge === ""
                size: 15
                color: Theme.accent
                text: Icons.heart
            }

            Bars {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.keyBadge === ""
                playing: Media.playing && peek.shown
            }

            KeyBadge {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.keyBadge !== ""
                key: Media.keyBadge
            }
        }
    }

    // The media key just pressed, on a 28 px disc in place of the
    // equalizer; it pops (260 ms OutBack from 0.6) on every new key.
    component KeyBadge: Rectangle {
        id: badge

        property string key

        width: 28
        height: 28
        radius: 14
        color: Theme.fillHover

        onKeyChanged: if (key !== "" && !Theme.reducedMotion) pop.restart()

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
            size: 15
            text: badge.key === "next" ? Theme.glyph.next : badge.key === "previous" ? Theme.glyph.previous : badge.key === "play" ? Theme.glyph.play : Theme.glyph.pause
        }
    }
}
