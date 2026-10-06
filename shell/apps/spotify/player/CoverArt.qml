pragma ComponentBehavior: Bound

// Cover art clipped to a rounded square or circle: image, 2x2 mosaic, a tinted tile until it loads, or a skeleton.
import QtQuick
import Quickshell.Widgets
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

// Cover art clipped to a rounded square (or a circle for artists). Until
// the image arrives, or when there is none, a quiet tile tinted from the
// item's name stands in, so lists never show holes; with `tone` set (the
// empty player tile) it is that surface fading into the sheet. `mosaic`
// (four urls) draws a 2x2 grid for playlists without art; `skeleton` is
// the connecting state (a sweeping bone with the glyph).
ClippingRectangle {
    id: art

    property string source: ""
    property var mosaic: []
    // Name the fallback tint is derived from.
    property string seed: ""
    // A theme surface that replaces the seed's tint (the empty player tile).
    property color tone: "transparent"
    property string glyph: Icons.note
    property real glyphSize: Math.round(width * 0.42)
    property bool round: false
    property bool skeleton: false
    readonly property bool hasMosaic: mosaic && mosaic.length >= 4 && source === ""
    readonly property bool loaded: hasMosaic || image.status === Image.Ready
    readonly property bool toned: tone.a > 0

    readonly property real hue: {
        let h = 0;
        for (let i = 0; i < seed.length; i++)
            h = (h * 31 + seed.charCodeAt(i)) % 360;
        return h / 360;
    }

    radius: round ? width / 2 : Math.max(4, width * 0.2)
    color: "transparent"

    // The seed's tile is a dark identity color standing in for art, the
    // same in every theme (its glyph is a white veil, below).
    Rectangle {
        anchors.fill: parent
        visible: !art.loaded && !art.skeleton
        gradient: Gradient {
            orientation: Gradient.Vertical

            GradientStop {
                position: 0
                color: art.toned ? art.tone : Qt.hsla(art.hue, 0.32, 0.26, 1)
            }
            GradientStop {
                position: 1
                color: art.toned ? Theme.mix(art.tone, Theme.sheet, 0.5) : Qt.hsla((art.hue + 0.08) % 1, 0.38, 0.13, 1)
            }
        }
    }

    Bone {
        anchors.fill: parent
        radius: 0
        visible: art.skeleton
    }

    Glyph {
        anchors.centerIn: parent
        visible: !art.loaded || art.skeleton
        size: art.glyphSize
        color: art.toned || art.skeleton ? Theme.inkFaint : Qt.rgba(1, 1, 1, 0.5)
        text: art.glyph
    }

    Image {
        id: image

        anchors.fill: parent
        visible: !art.skeleton && !art.hasMosaic
        source: art.skeleton ? "" : art.source
        sourceSize.width: art.width * 2
        sourceSize.height: art.height * 2
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        opacity: status === Image.Ready ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
    }

    Grid {
        anchors.fill: parent
        visible: art.hasMosaic && !art.skeleton
        columns: 2

        Repeater {
            model: art.hasMosaic ? art.mosaic.slice(0, 4) : []

            delegate: Image {
                required property string modelData

                width: art.width / 2
                height: art.height / 2
                source: modelData
                sourceSize.width: art.width
                sourceSize.height: art.height
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
    }
}
