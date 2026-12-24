// The real camera behind the floating window: QtMultimedia's capture of the chosen device, at the chosen quality, into the window's VideoOutput; loaded by URL.
import QtMultimedia
import QtQuick
import qs.services.camera

// `failed` from an error (another app holds the camera, or it was
// unplugged) to the next picture: Qt keeps the last error after a start
// that worked. The window calls retry() meanwhile.
Item {
    id: source

    property var output: null
    property string device
    property string quality
    property bool failed: false
    readonly property var chosen: Cameras.device(device)

    function retry() {
        camera.active = false;
        camera.active = true;
    }

    CaptureSession {
        videoOutput: source.output

        camera: Camera {
            id: camera

            cameraDevice: source.chosen
            onErrorOccurred: source.failed = true
        }
    }

    Connections {
        target: source.output

        function onSourceRectChanged() {
            if (source.output.sourceRect.width > 0)
                source.failed = false;
        }
    }

    // The format goes before the start, and again with another device or
    // quality; one that is not the device's is ignored by Qt.
    function apply() {
        camera.active = false;
        const format = Cameras.format(chosen, quality);
        if (format)
            camera.cameraFormat = format;
        camera.active = true;
    }

    onChosenChanged: Qt.callLater(apply)
    onQualityChanged: Qt.callLater(apply)
    Component.onCompleted: Qt.callLater(apply)
}
