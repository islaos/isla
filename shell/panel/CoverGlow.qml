// A soft elliptical glow of the cover's color, behind the media card's art.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// A 260 x 220 radial glow, `tone` at the center fading out at the edge, at
// 35% while `on` (14% on a light card, where a dark cover's tone would
// muddy it). The color eases over 600 ms when the song changes. The card
// clips it to its rounded shape.
Item {
    id: glow

    // The cover's own color (identity, never under text it must carry).
    property color tone: "transparent"
    property bool on: false
    property color shown: tone

    width: 260
    height: 220
    opacity: on ? (Theme.dark ? 0.35 : 0.14) : 0
    visible: opacity > 0.001

    Behavior on shown {
        ColorAnimation {
            duration: 600
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: 600
            easing.type: Easing.OutCubic
        }
    }

    // A circle squashed to the ellipse: a radial gradient is round.
    Shape {
        width: glow.width
        height: glow.width
        y: (glow.height - glow.width) / 2
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            origin.y: glow.width / 2
            yScale: glow.height / glow.width
        }

        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: glow.width / 2
                centerY: glow.width / 2
                centerRadius: glow.width / 2
                focalX: centerX
                focalY: centerY

                GradientStop {
                    position: 0
                    color: glow.shown
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(glow.shown, 0)
                }
            }

            PathRectangle {
                width: glow.width
                height: glow.width
            }
        }
    }
}
