// Isla Viewer's seek bar: a 6 tall track with the played part and a 16 knob that follow the video in C++, a press or drag seeking there.
import QtQuick
import qs.apps.viewer.native
import qs.services.state

// The mock's `.track`: radius 3, `fillHover`; the played part and the
// knob in `ink` (NativeProgress). A drag seeks at most every 80 ms and
// once more where it is let go, so the player is not flooded with seeks.
Item {
    id: seek

    property var video: null
    property int pendingMs: -1

    function msAt(x) {
        const d = video ? video.durationMs : 0;
        return Math.round(Math.max(0, Math.min(1, x / width)) * d);
    }

    function send() {
        if (video && pendingMs >= 0)
            video.seek(pendingMs);
        pendingMs = -1;
    }

    implicitHeight: 36

    Accessible.role: Accessible.Slider
    Accessible.name: qsTrId("viewer.seekBar.seek")

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.fillHover

        Loader {
            anchors.fill: parent
            active: ViewerKit.ok && seek.video !== null
            sourceComponent: ViewerKit.progress
            onLoaded: {
                item.video = Qt.binding(() => seek.video);
                item.fillColor = Qt.binding(() => Theme.ink);
            }
        }
    }

    Timer {
        id: throttle

        interval: 80
        onTriggered: seek.send()
    }

    MouseArea {
        anchors.fill: parent
        enabled: seek.video !== null && seek.video.durationMs > 0
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => {
            seek.pendingMs = seek.msAt(mouse.x);
            seek.send();
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            seek.pendingMs = seek.msAt(mouse.x);
            if (!throttle.running)
                throttle.start();
        }
        onReleased: mouse => {
            throttle.stop();
            seek.pendingMs = seek.msAt(mouse.x);
            seek.send();
        }
    }
}
