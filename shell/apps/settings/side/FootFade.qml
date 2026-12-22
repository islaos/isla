// The sidebar's foot: the list fades into its face (the mock masks the list).
import QtQuick
import qs.services.state

Rectangle {
    x: 0
    y: parent.height - 28
    width: parent.width
    height: 28
    gradient: Gradient {
        GradientStop {
            position: 0
            color: "transparent" // i18n: not text
        }
        GradientStop {
            position: 1
            color: Theme.raised
        }
    }
}
