// The soft dark fade at a picker tile's foot, under its name; `radius` rounds its top corners where the fade is still clear.
import QtQuick
import qs.services.state

Rectangle {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: 40
    gradient: Gradient {
        GradientStop {
            position: 0
            color: Qt.alpha(Theme.scrim, 0)
        }
        GradientStop {
            position: 1
            color: Theme.scrim
        }
    }
}
