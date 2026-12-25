// The soft dark fade under a preview's title, so white text reads on any picture.
import QtQuick
import qs.services.state

Rectangle {
    anchors {
        left: parent.left
        right: parent.right
        bottom: parent.bottom
    }
    height: 40
    gradient: Gradient {
        GradientStop {
            position: 0
            color: Qt.alpha(Theme.scrim, 0)
        }
        GradientStop {
            position: 1
            color: Qt.alpha(Theme.scrim, 0.45)
        }
    }
}
