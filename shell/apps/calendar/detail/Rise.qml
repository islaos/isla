// Staggered entry of a detail section: fades in from 6 px lower over 280 ms, `order` x 35 ms after the event changes.
import QtQuick
import qs.services.state

Item {
    id: rise

    // Changing it replays the entry (the selected event's id).
    property string key
    property int order: 0
    default property alias content: holder.data
    property real progress: 1
    property bool shown: true

    implicitHeight: holder.childrenRect.height
    visible: shown

    function play() {
        anim.stop();
        if (Theme.reducedMotion) {
            progress = 1;
            return;
        }
        progress = 0;
        pause.duration = order * 35;
        anim.start();
    }

    onKeyChanged: play()
    Component.onCompleted: play()

    SequentialAnimation {
        id: anim

        PauseAnimation {
            id: pause
        }
        NumberAnimation {
            target: rise
            property: "progress"
            to: 1
            duration: 280
            easing.type: Easing.OutCubic
        }
    }

    Item {
        id: holder

        width: parent.width
        height: childrenRect.height
        opacity: rise.progress
        transform: Translate {
            y: 6 * (1 - rise.progress)
        }
    }
}
