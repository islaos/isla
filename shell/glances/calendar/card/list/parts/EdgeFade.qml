// A fade at the top or bottom edge of the Agenda list box, in the box's own colour.
import QtQuick

// 22 px on top (while scrolled), 28 px at the bottom (while more is
// below); the corners follow the box's radius.
Rectangle {
    id: fade

    property bool atTop: true
    property color tone: "transparent"
    property real round: 22

    y: atTop ? 0 : parent.height - height
    width: parent.width
    height: atTop ? 22 : 28
    topLeftRadius: atTop ? round : 0
    topRightRadius: atTop ? round : 0
    bottomLeftRadius: atTop ? 0 : round
    bottomRightRadius: atTop ? 0 : round
    gradient: Gradient {
        GradientStop {
            position: 0
            color: fade.atTop ? fade.tone : Qt.alpha(fade.tone, 0)
        }
        GradientStop {
            position: 1
            color: fade.atTop ? Qt.alpha(fade.tone, 0) : fade.tone
        }
    }
}
