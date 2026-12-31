// Isla Viewer's volume: a 96 wide track with the level in ink and a 16 knob, a press, drag or wheel setting it, muted shown as an empty track.
import QtQuick
import qs.services.state

// The mock's `.track.vol`. The level is the sink's (ViewVideo.volume);
// mute keeps it and empties the bar until unmuted. Up and Down step it
// from the keyboard (Playback.nudge).
Item {
    id: bar

    required property var playback
    readonly property real shown: playback.muted ? 0 : playback.volume

    function setAt(x) {
        playback.volume = Math.max(0, Math.min(1, x / width));
        playback.muted = false;
    }

    implicitWidth: 96
    implicitHeight: 36

    Accessible.role: Accessible.Slider
    Accessible.name: qsTrId("viewer.volumeBar.volume")

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.fillHover

        Rectangle {
            width: Math.max(height, parent.width * bar.shown)
            height: parent.height
            radius: 3
            color: Theme.ink
            visible: bar.shown > 0
        }
        Rectangle {
            x: parent.width * bar.shown - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: Theme.ink
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => bar.setAt(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                bar.setAt(mouse.x);
        }
        onWheel: wheel => bar.playback.nudge(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
    }
}
