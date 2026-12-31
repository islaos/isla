// A segmented control's thumb: one raised pill under the chosen label, sliding on the slide spring so the choice is seen to move.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: thumb

    property real chosenX: 0
    property real chosenW: 0
    // False until the first layout: the pill starts under the choice.
    property bool ready: false
    property bool shown: false

    Spring {
        id: thumbX

        target: thumb.chosenX
        follow: !thumb.ready
        response: 0.36
        dampingFraction: 0.8
    }
    Spring {
        id: thumbW

        target: thumb.chosenW
        follow: !thumb.ready
        response: 0.36
        dampingFraction: 0.8
    }
    Rectangle {
        x: 4 + thumbX.value
        y: 5
        width: thumbW.value
        height: 28
        radius: 14
        visible: thumb.shown
        color: Theme.shadow
        opacity: Theme.dark ? 0 : 1
    }
    Rectangle {
        x: 4 + thumbX.value
        y: 4
        width: thumbW.value
        height: 28
        radius: 14
        visible: thumb.shown
        color: Theme.overlay
    }
}
