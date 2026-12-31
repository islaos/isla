pragma ComponentBehavior: Bound

// One line of the drawn voice: its name, then 28 bars that spring to their state and bob while the gate runs.
import QtQuick
import qs.services.state
import qs.ui
import "shape.js" as Shape

Item {
    id: line

    property string glyph
    property string title
    property color color
    property bool muted: false
    property bool noiseCut: false
    // The bars' opacity.
    property real level: 1
    required property var gate

    width: parent ? parent.width : 0
    height: 32

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 14
        color: Theme.inkDim
        text: line.glyph
    }

    Text {
        x: 22
        width: 88
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: line.title
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Item {
        id: bars

        x: 122
        width: line.width - x
        height: line.height
        opacity: fade.value

        Spring {
            id: fade

            target: line.level
            response: 0.42
            dampingFraction: 0.9
            epsilon: 0.001
            window: line.Window.window
        }

        Repeater {
            model: 28

            delegate: Rectangle {
                id: bar

                required property int index
                property real bob: 1
                readonly property int half: (700 + index % 5 * 110) / 4

                x: index * (bars.width - width) / 27
                width: 4
                height: 32
                radius: 2
                color: line.color
                transform: Scale {
                    origin.y: 16
                    yScale: rest.value * bar.bob
                }

                Spring {
                    id: rest

                    target: Shape.level(bar.index, line.muted, line.noiseCut)
                    response: 0.36
                    dampingFraction: 0.8
                    epsilon: 0.001
                    window: line.Window.window
                }

                SequentialAnimation on bob {
                    loops: Animation.Infinite
                    running: !Theme.reducedMotion
                    paused: running && !line.gate.running
                    onRunningChanged: if (!running)
                        bar.bob = 1

                    NumberAnimation {
                        to: 0.45
                        duration: bar.half
                    }
                    NumberAnimation {
                        to: 0.8
                        duration: bar.half
                    }
                    NumberAnimation {
                        to: 0.3
                        duration: bar.half
                    }
                    NumberAnimation {
                        to: 1
                        duration: bar.half
                    }
                }
            }
        }
    }
}
