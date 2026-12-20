// A vertical alpha mask for a scrolling pane: transparent at the top edge to opaque, and opaque to transparent at the foot.
import QtQuick

// Set it as `maskSource` of a MultiEffect on the pane's layer
// (`maskEnabled: true`). `head` and `foot` are the fade lengths in px:
// the Storybook's `linear-gradient(transparent, #000 12px, #000
// calc(100% - 24px), transparent)`. It is never drawn itself.
Item {
    id: mask

    property real head: 12
    property real foot: 24

    visible: false
    layer.enabled: true

    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#00000000"
            }
            GradientStop {
                position: Math.min(0.5, mask.head / Math.max(1, mask.height))
                color: "#ff000000"
            }
            GradientStop {
                position: Math.max(0.5, 1 - mask.foot / Math.max(1, mask.height))
                color: "#ff000000"
            }
            GradientStop {
                position: 1
                color: "#00000000"
            }
        }
    }
}
