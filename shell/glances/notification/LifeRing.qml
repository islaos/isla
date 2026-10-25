// A temporary glance's time left on screen: an 18 px ring that empties clockwise from the top.
import QtQuick
import QtQuick.Shapes
import qs.services.state

// `value` 1 is full, 0 empty. A faint full track under the coloured arc.
// `drainMs` above 0 empties it from `value` in that time, linearly: the
// arc's sweep is animated itself, so no script runs per frame. Like the
// per-frame value it replaces, the arc goes clear once under 0.5% left.
// Local until the shared progress ring (qs.glances.parts) is merged.
Item {
    id: ring

    property real value: 1
    property int drainMs: 0
    property color color: Theme.accent
    // The notification row multiplies both by Theme.notice.
    property real size: 18
    property real stroke: 2.5
    readonly property real arcRadius: (size - stroke) / 2
    readonly property real start: Math.max(0, Math.min(1, value))
    // The drain reached the last 0.5%.
    property bool drained: false

    implicitWidth: size
    implicitHeight: size

    function restart() {
        drain.stop();
        drained = false;
        arc.sweepAngle = 360 * start;
        if (drainMs <= 0 || start <= 0.005)
            return;
        toEdge.duration = Math.round(drainMs * (start - 0.005) / start);
        toEnd.duration = Math.round(drainMs * 0.005 / start);
        drain.start();
    }

    onStartChanged: restart()
    onDrainMsChanged: restart()
    Component.onCompleted: restart()

    SequentialAnimation {
        id: drain

        NumberAnimation {
            id: toEdge

            target: arc
            property: "sweepAngle"
            to: 360 * 0.005
        }
        PropertyAction {
            target: ring
            property: "drained"
            value: true
        }
        NumberAnimation {
            id: toEnd

            target: arc
            property: "sweepAngle"
            to: 0
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Theme.fillHover
            strokeWidth: ring.stroke

            PathAngleArc {
                centerX: ring.size / 2
                centerY: ring.size / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: ring.start > 0.005 && !ring.drained ? ring.color : "transparent"
            strokeWidth: ring.stroke
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                id: arc

                centerX: ring.size / 2
                centerY: ring.size / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: -90
            }
        }
    }
}
