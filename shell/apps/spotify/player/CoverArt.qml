// Cover art clipped to a rounded square or circle, with a tinted tile until it loads.
import QtQuick
import Quickshell.Widgets
import qs.apps.spotify
import qs.services.state
import qs.ui

// Cover art clipped to a rounded square (or a circle for artists). Until
// the image arrives, or when there is none, a quiet tile tinted from the
// item's name stands in, so lists never show holes.
ClippingRectangle {
    id: art

    property string source: ""
    // Name the fallback tint is derived from.
    property string seed: ""
    property string glyph: Icons.note
    property bool round: false

    readonly property real hue: {
        let h = 0;
        for (let i = 0; i < seed.length; i++)
            h = (h * 31 + seed.charCodeAt(i)) % 360;
        return h / 360;
    }

    radius: round ? width / 2 : Math.max(4, width * 0.2)
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        visible: image.status !== Image.Ready
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.hsla(art.hue, 0.32, 0.26, 1)
            }
            GradientStop {
                position: 1
                color: Qt.hsla((art.hue + 0.08) % 1, 0.38, 0.13, 1)
            }
        }

        Glyph {
            anchors.centerIn: parent
            size: Math.round(art.width * 0.42)
            color: Qt.alpha(Theme.ink, 0.5)
            text: art.glyph
        }
    }

    Image {
        id: image

        anchors.fill: parent
        source: art.source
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
}
