// The debounce sweep of the search field: a 30% accent band crossing along the bottom in 900 ms.
import QtQuick
import qs.ui
import qs.services.state

Item {
    id: sweep

    property bool busy: false

    x: 22
    y: parent.height - 2
    width: parent.width - 44
    height: 2
    clip: true
    opacity: sweep.busy ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: 160
        }
    }

    Rectangle {
        width: parent.width * 0.3
        height: 2
        radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Qt.alpha(Theme.accent, 0)
            }
            GradientStop {
                position: 0.5
                color: Theme.accent
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Theme.accent, 0)
            }
        }

        XAnimator on x {
            from: -0.3 * sweep.width
            to: sweep.width
            duration: 900
            loops: Animation.Infinite
            running: sweep.busy && !Theme.reducedMotion
        }
    }
}
