// The media card's progress bar: 4 px at rest, 6 px with a 12 px knob on hover, seeks on release.
import QtQuick
import qs.services.state

// Shows `fraction` (0..1); while pressed it previews where the release will
// land (`preview`, seconds of `length`) and emits `seek(seconds)` on release.
Item {
    id: bar

    property real fraction: 0
    property real length: 0
    property bool seekable: true
    readonly property bool pressed: mouse.pressed
    readonly property real preview: mouse.preview
    readonly property bool lifted: mouse.containsMouse || mouse.pressed

    signal seek(real seconds)

    implicitHeight: 18

    Rectangle {
        id: groove

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: bar.lifted ? 6 : 4
        radius: 3
        color: Theme.fillPress

        Behavior on height {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            width: Math.max(groove.height, groove.width * bar.fraction)
            height: parent.height
            radius: parent.radius
            color: Theme.ink
        }
    }

    Rectangle {
        x: bar.width * bar.fraction - 6
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        height: 12
        radius: 6
        color: Theme.ink
        scale: bar.lifted ? 1 : 0

        Behavior on scale {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: mouse

        property real preview: 0

        function at(x) {
            return Math.max(0, Math.min(1, x / width)) * bar.length;
        }

        anchors.fill: parent
        enabled: bar.seekable
        hoverEnabled: true
        cursorShape: bar.seekable ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true

        onPressed: event => preview = at(event.x)
        onPositionChanged: event => {
            if (pressed)
                preview = at(event.x);
        }
        onReleased: event => bar.seek(at(event.x))

        Accessible.role: Accessible.Slider
        Accessible.name: "Playback position"
    }
}
