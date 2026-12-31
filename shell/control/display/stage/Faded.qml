// A part of the illustration whose opacity travels on the value spring, or follows a drag.
import QtQuick
import qs.ui.motion

Item {
    id: faded

    property real amount: 0
    property bool follow: false

    opacity: travel.value
    visible: opacity > 0.001

    ValueSpring {
        id: travel

        target: faded.amount
        follow: faded.follow
        window: faded.Window.window
    }
}
