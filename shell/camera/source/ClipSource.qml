// The sandbox's stand-in for a camera: a clip played in a loop into the window's VideoOutput (ISLA_CAMERA_FAKE); loaded by URL.
import QtMultimedia
import QtQuick
import qs.services.camera

// The same properties as CameraSource; a path with no clip fails, as a
// camera another app holds does.
Item {
    id: source

    property var output: null
    property string device
    property string quality
    readonly property bool failed: player.error !== MediaPlayer.NoError

    function retry() {
        player.stop();
        player.play();
    }

    MediaPlayer {
        id: player

        source: "file://" + Cameras.fake
        videoOutput: source.output
        loops: MediaPlayer.Infinite
        autoPlay: true
    }
}
