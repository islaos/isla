// A soft elliptical glow of the cover's color, behind the media card's art.
import QtQuick
import QtQuick.Shapes

// A 260 x 220 radial glow, `tone` at the center fading out at the edge, at
// 35% while `on`. The color eases over 600 ms when the song changes. The
// card clips it to its rounded shape.
Item {
    id: glow

    property color tone: "#000000"
    property bool on: false
    property color shown: tone

    width: 260
    height: 220
    opacity: on ? 0.35 : 0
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
                    color: Qt.rgba(glow.shown.r, glow.shown.g, glow.shown.b, 0)
                }
            }

            PathRectangle {
                width: glow.width
                height: glow.width
            }
        }
    }
}
