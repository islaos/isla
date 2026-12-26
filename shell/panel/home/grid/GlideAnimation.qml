// The grid's move: 220 ms on the design's ease out, cubic-bezier(.23, 1, .32, 1).
import QtQuick

NumberAnimation {
    duration: 220
    easing.type: Easing.BezierSpline
    easing.bezierCurve: [0.23, 1, 0.32, 1, 1, 1]
}
