// A chip's dashed outline (a missing field you can click).
import QtQuick
import QtQuick.Shapes
import qs.services.state

Shape {
    id: dash

    required property var host

    anchors.fill: parent
    visible: dash.host.dashed
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: "transparent"
        strokeColor: Theme.inkFaint
        strokeWidth: 1
        strokeStyle: ShapePath.DashLine
        dashPattern: [3, 2]

        PathRectangle {
            x: 0.5
            y: 0.5
            width: dash.host.width - 1
            height: dash.host.height - 1
            radius: dash.host.radius - 0.5
        }
    }
}
