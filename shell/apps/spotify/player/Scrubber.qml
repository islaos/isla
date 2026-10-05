// Thin capsule slider for playback position and volume.
import QtQuick
import qs.services.state

// Thin capsule slider for the playback position and the volume. It thickens
// under the pointer, follows a drag locally, and reports the new value on
// release (or on every move when `live`).
Item {
    id: scrubber

    // 0..1 from the model; ignored while dragging.
    property real value: 0
    property bool live: false
    property bool enabledInput: true
    property string label
    readonly property bool dragging: mouse.pressed
    readonly property real shown: dragging ? dragValue : Math.max(0, Math.min(1, value))
    property real dragValue: 0

    signal moved(real value)

    implicitHeight: 16
    Accessible.role: Accessible.Slider
    Accessible.name: label

    function valueAt(x) {
        return Math.max(0, Math.min(1, x / width));
    }

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: mouse.containsMouse || scrubber.dragging ? 7 : 4
        radius: height / 2
        color: Qt.alpha(Theme.ink, 0.18)

        Behavior on height {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            width: Math.max(track.height, track.width * scrubber.shown)
            height: parent.height
            radius: parent.radius
            color: scrubber.enabledInput ? Theme.ink : Theme.inkFaint
            visible: scrubber.shown > 0
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        enabled: scrubber.enabledInput
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: event => {
            scrubber.dragValue = scrubber.valueAt(event.x);
            if (scrubber.live)
                scrubber.moved(scrubber.dragValue);
        }
        onPositionChanged: event => {
            if (!pressed)
                return;
            scrubber.dragValue = scrubber.valueAt(event.x);
            if (scrubber.live)
                scrubber.moved(scrubber.dragValue);
        }
        onReleased: scrubber.moved(scrubber.dragValue)
        onWheel: event => {
            if (scrubber.live)
                scrubber.moved(Math.max(0, Math.min(1, scrubber.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))));
        }
    }
}
