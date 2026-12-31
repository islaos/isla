// The illustration's picture: a sun, a flag, a hill and a dark cave with something hidden in it.
import QtQuick
import QtQuick.Shapes
import qs.services.state

Item {
    id: scene

    property var look
    property bool follow: false
    readonly property color ground: Theme.dark ? Theme.sheet : Theme.ink

    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        color: Theme.mix(Theme.accent, scene.ground, 0.55)
    }

    Shape {
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: Theme.mix(Theme.success, scene.ground, 0.4)

            PathAngleArc {
                centerX: 90
                centerY: 148
                radiusX: 110
                radiusY: 50
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    Rectangle {
        x: parent.width - width
        y: parent.height - height
        width: 110
        height: 76
        topLeftRadius: 50
        color: scene.ground
    }

    Faded {
        anchors.fill: parent
        amount: scene.look.lifted
        follow: scene.follow

        Rectangle {
            x: parent.width - width
            y: parent.height - height
            width: 110
            height: 76
            topLeftRadius: 50
            color: Theme.mix(scene.ground, Theme.inkFaint, 0.5)

            Rectangle {
                x: 57
                y: 37
                width: 18
                height: 18
                radius: 9
                color: Theme.inkFaint
            }
        }
    }

    Faded {
        amount: scene.look.vivid
        follow: scene.follow

        Rectangle {
            x: 24
            y: 18
            width: 26
            height: 26
            radius: 13
            color: Theme.warning
        }

        Rectangle {
            x: 120
            y: 62
            width: 22
            height: 16
            color: Theme.danger
        }
    }
}
