// The cover aura: a low, soft glow of the cover's dominant color behind it that never reaches the island's edge.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.apps.spotify
import qs.services.state

// `mode`: "off" (browse, setup, keys), "on" (player: an ellipse with radii
// 320 x 220 around the cover at 56, 54; tone 30% at the center, 10% at 45%,
// clear at 75%) or "wide" (lyrics: radii 460 x 300 at the top center, 22%
// to clear at 70%). Light themes soften it, a tint on a light sheet reads
// as dirt: the player 14% to 5% in a 240 x 170 ellipse, the lyrics 12% in
// 460 x 220. Two static gradient shapes, scaled to ellipses once; only
// their opacity and the tone (600 ms) animate.
Item {
    id: aura

    property string mode: "off"
    property color tone: Spotify.coverTone
    // Black is CoverTone's "no tone" (no cover image): nothing to glow.
    readonly property bool lit: Spotify.track !== null && Spotify.coverTone.hsvValue > 0

    Behavior on tone {
        ColorAnimation {
            duration: 600
        }
    }

    component Glow: Shape {
        id: glow

        property real cx: 0
        property real cy: 0
        property real rx: 100
        property real ry: 100
        property bool on: false
        // Tone alpha at the center and at `midAt`; clear from `clearAt`.
        property real inner: 0.3
        property real mid: 0.1
        property real midAt: 0.45
        property real clearAt: 0.75

        x: cx - rx
        y: cy - rx
        width: 2 * rx
        height: 2 * rx
        opacity: on && aura.lit ? 1 : 0
        visible: opacity > 0.01
        preferredRendererType: Shape.GeometryRenderer
        transform: Scale {
            origin.x: glow.rx
            origin.y: glow.rx
            yScale: glow.ry / glow.rx
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 600
                easing.type: Easing.OutCubic
            }
        }

        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: glow.rx
                centerY: glow.rx
                centerRadius: glow.rx
                focalX: glow.rx
                focalY: glow.rx

                GradientStop {
                    position: 0
                    color: Qt.alpha(aura.tone, glow.inner)
                }
                GradientStop {
                    position: glow.midAt
                    color: Qt.alpha(aura.tone, glow.mid)
                }
                GradientStop {
                    position: glow.clearAt
                    color: Qt.alpha(aura.tone, 0)
                }
            }

            PathRectangle {
                width: glow.width
                height: glow.height
            }
        }
    }

    Glow {
        cx: 56
        cy: 54
        rx: Theme.dark ? 320 : 240
        ry: Theme.dark ? 220 : 170
        on: aura.mode === "on"
        inner: Theme.dark ? 0.3 : 0.14
        mid: Theme.dark ? 0.1 : 0.05
    }

    Glow {
        cx: aura.width / 2
        cy: 0
        rx: 460
        ry: Theme.dark ? 300 : 220
        on: aura.mode === "wide"
        inner: Theme.dark ? 0.22 : 0.12
        mid: Theme.dark ? 0.11 : 0.06
        midAt: 0.35
        clearAt: 0.7
    }
}
