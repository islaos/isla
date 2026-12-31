pragma ComponentBehavior: Bound

// A Control center slider: a 6 px track, the ink progress and a 16 px thumb; drag, click, wheel or the arrows (through its row) move it.
import QtQuick
import qs.services.state

// HANDOFF "Slider": track 6, radius 3, `fillHover`; progress and thumb in
// ink. `value` (0..1) is the live level; while dragged the thumb follows
// the pointer and every move reports `moved` at once (the node's volume
// follows behind it). step(dir) moves it 5% (a wheel notch, an arrow).
Item {
    id: slider

    property real value: 0
    property bool focused: false
    property string label

    // A stepped slider: `steps` equal stops, marked by dots under the track.
    property int steps: 0

    signal moved(real value)

    readonly property real shown: drag.pressed ? drag.at : Math.max(0, Math.min(1, value))
    readonly property bool pressed: drag.pressed
    readonly property real stride: steps > 0 ? 1 / steps : 0.05

    function step(dir) {
        moved(Math.max(0, Math.min(1, Math.round(Math.min(1, value) / stride + dir) * stride)));
    }

    implicitHeight: 24

    Accessible.role: Accessible.Slider
    Accessible.name: label
    Accessible.onIncreaseAction: step(1)
    Accessible.onDecreaseAction: step(-1)

    Rectangle {
        id: track

        x: 8
        width: slider.width - 16
        anchors.verticalCenter: parent.verticalCenter
        height: 6
        radius: 3
        color: Theme.fillHover

        Rectangle {
            width: Math.max(track.height, track.width * slider.shown)
            height: parent.height
            radius: parent.radius
            visible: slider.shown > 0
            color: Theme.ink
        }
    }

    Repeater {
        model: slider.steps > 0 ? slider.steps + 1 : 0

        delegate: Rectangle {
            required property int index

            x: track.x + track.width * index / slider.steps - 1.5
            y: slider.height - 4
            width: 3
            height: 3
            color: Theme.inkFaint
        }
    }

    Rectangle {
        x: track.x + track.width * slider.shown - 8
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 8
        color: Theme.ink
        // The mock grows the thumb to 1.25 while it is held.
        scale: drag.pressed ? 1.25 : 1

        Behavior on scale {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }
    }

    Ring {
        shown: slider.focused
        cornerRadius: 12
    }

    MouseArea {
        id: drag

        property real at: 0

        function follow() {
            const to = Math.max(0, Math.min(1, (mouseX - track.x) / track.width));
            at = slider.steps > 0 ? Math.round(to / slider.stride) * slider.stride : to;
            slider.moved(at);
        }

        anchors.fill: parent
        anchors.topMargin: -8
        anchors.bottomMargin: -8
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: follow()
        onPositionChanged: if (pressed)
            follow()
    }

    WheelHandler {
        property real pending: 0

        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (pending * event.angleDelta.y < 0)
                pending = 0;
            pending += event.angleDelta.y;
            const steps = pending > 0 ? Math.floor(pending / 120) : Math.ceil(pending / 120);
            if (steps !== 0) {
                pending -= steps * 120;
                slider.step(steps);
            }
        }
    }
}
