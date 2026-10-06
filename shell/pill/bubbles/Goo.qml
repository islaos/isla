pragma ComponentBehavior: Bound

// The goo under the bubbles and ears: the pill, their rects and the hourglass necks blurred and thresholded into one blob of the island's color.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.services.state

// SPEC 4.3: the pill's rect, each bubble's and ear's rect and their necks
// are drawn into one hidden layer, blurred (about the mock's 4 px
// deviation) and cut at alpha 0.45 (the mock's matrix 20 / -9), so where
// two shapes come close their edges melt into concave fillets and a thin
// neck breaks in the middle. Drawn under the real bodies, which stay
// crisp. The layer starts 48 px above the window so the shapes' tops (at
// -40) blur without an edge; items give their rects (`gooRect`) and neck
// paths (`gooNeck`) in window coordinates plus that offset.
Item {
    id: goo

    // Window coordinates of the pill: { l, r, t, b } and its radius.
    property var pill: ({
            l: 0,
            r: 0,
            t: 0,
            b: 32
        })
    property real pillRadius: 16
    // The island body's color now (rest, or toward the sheet while open):
    // the blob is drawn in it. The shapes below are only its mask.
    property color tone: Theme.rest
    // Bubble and Ear items.
    property var items: []

    readonly property int lift: 48

    y: -lift
    height: 220
    visible: items.length > 0

    // Visible so its Shapes polish (a hidden Shape never builds its
    // path); kept off screen by the hiding source below. Their black is
    // only the mask's alpha, never on screen.
    Item {
        id: shapes

        anchors.fill: parent

        Rectangle {
            x: goo.pill.l
            y: goo.lift - 40
            width: goo.pill.r - goo.pill.l
            height: goo.pill.b + 40
            radius: goo.pillRadius
            color: "#000000"
        }

        Repeater {
            model: goo.items

            Item {
                id: part

                required property var modelData
                readonly property var r: modelData.gooRect

                anchors.fill: parent

                Rectangle {
                    visible: part.r.on
                    x: part.r.x
                    y: goo.lift + part.r.y
                    width: Math.max(0, part.r.w)
                    height: Math.max(0, part.r.h)
                    radius: Math.max(0, part.r.r)
                    color: "#000000"
                }

                Shape {
                    anchors.fill: parent
                    visible: part.modelData.gooNeck !== ""

                    ShapePath {
                        fillColor: "#000000"
                        strokeWidth: -1

                        PathSvg {
                            path: part.modelData.gooNeck || "M0 0"
                        }
                    }
                }
            }
        }
    }

    ShaderEffectSource {
        id: shapesTex

        anchors.fill: parent
        sourceItem: shapes
        hideSource: true
        live: goo.visible
        visible: false
    }

    // The blur, captured into a texture (hidden from the scene) for the
    // threshold's mask.
    MultiEffect {
        id: blur

        anchors.fill: parent
        source: shapesTex
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 20
        blur: 1
    }

    ShaderEffectSource {
        id: blurred

        anchors.fill: parent
        sourceItem: blur
        hideSource: true
        visible: false
    }

    Rectangle {
        id: ink

        anchors.fill: parent
        color: goo.tone
        visible: false
        layer.enabled: goo.visible
    }

    MultiEffect {
        anchors.fill: parent
        source: ink
        maskEnabled: true
        maskSource: blurred
        maskThresholdMin: 0.45
        maskSpreadAtMin: 0.08
    }
}
