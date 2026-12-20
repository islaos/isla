// Long paths keep their tail in view; the cut head fades into the sheet instead of ending mid-letter.
import QtQuick
import qs.services.state

Rectangle {
    width: 28
    gradient: Gradient {
        orientation: Gradient.Horizontal

        GradientStop {
            position: 0
            color: Theme.sheet
        }
        GradientStop {
            position: 1
            color: Qt.alpha(Theme.sheet, 0)
        }
    }
}
