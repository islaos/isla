// The browser list's cut edges: 18 px fades into the sheet at the top while scrolled and at the bottom while more follows.
import QtQuick
import qs.services.state

// `atStart` and `atEnd` come from the list's row window, which changes
// them only when the list reaches or leaves an end.
Item {
    id: fades

    property bool shown: true
    property bool atStart: true
    property bool atEnd: true

    Rectangle {
        width: parent.width
        height: 18
        visible: fades.shown && !fades.atStart
        gradient: Gradient {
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
    Rectangle {
        y: parent.height - height
        width: parent.width
        height: 18
        visible: fades.shown && !fades.atEnd
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Theme.sheet, 0)
            }
            GradientStop {
                position: 1
                color: Theme.sheet
            }
        }
    }
}
