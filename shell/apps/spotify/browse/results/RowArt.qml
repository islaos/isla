pragma ComponentBehavior: Bound

// Art for browser rows, cards and heroes: a cover, a 2x2 mosaic, the Liked Songs tile, the playing equalizer.
import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.player
import qs.services.state

// Rows pass the row's image, mosaic, round and glyph fields. While the row
// plays, a dark veil with the equalizer covers the art (frozen when paused).
Item {
    id: art

    property real size: 40
    property string image: ""
    property var mosaic: []
    property bool round: false
    // note | album | artist | playlist | show | liked
    property string glyph: "note"
    property string seed: ""
    property bool playing: false
    property bool paused: false

    readonly property real radius: round ? size / 2 : Math.max(4, Math.round(size * 0.2))
    readonly property bool isMosaic: image === "" && mosaic && mosaic.length >= 4
    readonly property bool isLiked: image === "" && glyph === "liked"

    implicitWidth: size
    implicitHeight: size

    function glyphFor(name) {
        return {
            album: Icons.album,
            artist: Icons.artist,
            playlist: Icons.playlist,
            show: Icons.podcast,
            liked: Icons.heart
        }[name] || Icons.note;
    }

    CoverArt {
        anchors.fill: parent
        visible: !art.isMosaic && !art.isLiked
        radius: art.radius
        round: art.round
        source: art.image
        seed: art.seed
        glyph: art.glyphFor(art.glyph)
    }

    ClippingRectangle {
        anchors.fill: parent
        visible: art.isMosaic
        radius: art.radius
        color: Theme.raised

        Grid {
            columns: 2

            Repeater {
                model: art.isMosaic ? art.mosaic.slice(0, 4) : []

                delegate: Image {
                    required property string modelData

                    width: art.size / 2
                    height: art.size / 2
                    source: modelData
                    sourceSize.width: art.size
                    sourceSize.height: art.size
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }
            }
        }
    }

    // The Liked Songs tile: the white heart on Spotify's violet gradient,
    // drawn on a 300 unit box like the mock's cover and scaled to size.
    // Brand art: its colors stay in every theme.
    Shape {
        width: 300
        height: 300
        visible: art.isLiked
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            xScale: art.size / 300
            yScale: art.size / 300
        }

        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0
                y1: 0
                x2: 300
                y2: 300

                GradientStop {
                    position: 0
                    color: "#4b2ccf"
                }
                GradientStop {
                    position: 1
                    color: "#9ec3e8"
                }
            }

            PathRectangle {
                width: 300
                height: 300
                radius: art.radius * 300 / art.size
            }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: "#ffffff"

            PathSvg {
                path: "M150 222 C 60 160, 70 92, 118 92 C 136 92, 146 104, 150 114 C 154 104, 164 92, 182 92 C 230 92, 240 160, 150 222Z"
            }
        }
    }

    // A scrim on cover art: stays dark in every theme.
    Rectangle {
        anchors.fill: parent
        visible: art.playing
        radius: art.radius
        color: Qt.rgba(0, 0, 0, 0.55)

        Bars {
            anchors.centerIn: parent
            playing: !art.paused
        }
    }
}
