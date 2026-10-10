// A scrolled list box's edge fade: its own tone over the rows, 22 px at the top while scrolled, 28 at the bottom while more is below.
import QtQuick

// Spans the box (radius 22); `atTop` picks the edge and its rounding.
Rectangle {
    id: fade

    property color tone
    property bool atTop: true

    y: atTop ? 0 : parent.height - height
    width: parent.width
    height: atTop ? 22 : 28
    topLeftRadius: atTop ? 22 : 0
    topRightRadius: atTop ? 22 : 0
    bottomLeftRadius: atTop ? 0 : 22
    bottomRightRadius: atTop ? 0 : 22
    gradient: Gradient {
        GradientStop {
            position: 0
            color: Qt.alpha(fade.tone, fade.atTop ? 1 : 0)
        }
        GradientStop {
            position: 1
            color: Qt.alpha(fade.tone, fade.atTop ? 0 : 1)
        }
    }
}
