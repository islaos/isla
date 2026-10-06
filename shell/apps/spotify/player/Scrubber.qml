// Capsule slider for the playback position and the volume: hover knob, time or percent tooltip, drag preview, keys.
import QtQuick
import qs.apps.spotify.kit
import qs.services.state

// A 4 px capsule that grows to 6 px with a 12 px knob under the pointer
// (or with keyboard focus), and a tooltip that follows the pointer. A drag
// previews (`dragging`, `dragValue`) and commits on release; `live` commits
// while dragging too (the volume). The wheel steps `step` when live;
// Left/Right step `keyStep` and commit at once.
Item {
    id: scrubber

    // 0..1 from the model; ignored while dragging.
    property real value: 0
    property bool live: false
    property bool enabledInput: true
    property string label
    property real step: 0.05
    property real keyStep: step
    // Tooltip text for a fraction; null shows the percent.
    property var tipText: null
    // Spoken value (Accessible.value), e.g. "1:12 of 4:12".
    property string spokenValue: Math.round(value * 100) + "%"
    // Scenes pin the hover look at a fraction (-1: off).
    property real pinHover: -1
    // The surface under the slider: a 2 px ring of it parts the knob from the track.
    property color halo: Theme.sheet
    property real dragValue: 0
    readonly property bool dragging: mouse.pressed
    readonly property bool hovered: mouse.containsMouse || pinHover >= 0
    readonly property bool lifted: enabledInput && (hovered || dragging || activeFocus)
    readonly property real shownValue: dragging ? dragValue : Math.max(0, Math.min(1, value))
    // Where the tooltip points: the pointer, else the knob.
    readonly property real tipValue: dragging ? dragValue : mouse.containsMouse ? valueAt(mouse.mouseX) : pinHover >= 0 ? pinHover : shownValue

    signal moved(real value)

    implicitHeight: 20
    activeFocusOnTab: false
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Accessible.description: spokenValue

    function valueAt(x) {
        return Math.max(0, Math.min(1, x / width));
    }

    function stepBy(delta) {
        const v = Math.max(0, Math.min(1, value + delta));
        moved(v);
    }

    Keys.onLeftPressed: event => {
        if (enabledInput)
            stepBy(-keyStep);
    }
    Keys.onRightPressed: event => {
        if (enabledInput)
            stepBy(keyStep);
    }

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: scrubber.lifted ? 6 : 4
        radius: height / 2
        color: Qt.alpha(Theme.ink, 0.18)
        clip: true

        Behavior on height {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            width: track.width * scrubber.shownValue
            height: parent.height
            radius: parent.radius
            color: scrubber.enabledInput ? Theme.ink : Theme.inkFaint
        }
    }

    Item {
        id: knob

        x: Math.round(scrubber.width * scrubber.shownValue - 6)
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12
        scale: !scrubber.lifted ? 0 : scrubber.dragging ? 1.17 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: 8
            color: scrubber.halo
        }

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Theme.ink
        }
    }

    FocusRing {
        shown: scrubber.activeFocus
        radius: 10
    }

    Tooltip {
        y: -24
        anchorX: scrubber.width * scrubber.tipValue
        shown: scrubber.enabledInput && (scrubber.hovered || scrubber.dragging || scrubber.activeFocus)
        text: scrubber.tipText ? scrubber.tipText(scrubber.tipValue) : Math.round(scrubber.tipValue * 100) + "%"
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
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
                scrubber.stepBy(event.angleDelta.y > 0 ? scrubber.step : -scrubber.step);
        }
    }
}
