pragma ComponentBehavior: Bound

// The floating camera's picture, cut to its shape: the camera's frames covering the frame, mirrored, zoomed and tuned, with its border.
import QtMultimedia
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.services.camera
import qs.services.state
import "../services/camera/frame.js" as Rules

// Owns the camera's life: the source is loaded with the window and
// retried every 3 s while it fails, so the picture comes back by itself
// when a call lets the camera go or it is plugged in again.
ClippingRectangle {
    id: face

    readonly property var settings: FloatingCamera.settings
    // What the window shows of the picture (Rules.cover).
    readonly property var placed: Rules.cover(video.sourceRect, width, height, settings.zoom, settings.x, settings.y)
    readonly property bool tuned: settings.brightness !== 0 || settings.contrast !== 0 || settings.saturation !== 0
    // The loaded source, untyped: it is loaded by URL.
    readonly property var camera: loader.item
    readonly property bool failed: camera?.failed ?? false

    color: Theme.sheet
    // With no picture and no border, a hairline still shows the shape on a
    // wallpaper as dark or as light as the face.
    border.width: settings.border !== "none" ? 3 : FloatingCamera.live ? 0 : 1
    border.color: settings.border === "accent" ? Theme.accent : settings.border === "light" ? Theme.knob : Theme.border
    contentUnderBorder: true

    VideoOutput {
        id: video

        x: face.placed.x
        y: face.placed.y
        width: face.placed.width
        height: face.placed.height
        fillMode: VideoOutput.Stretch
        visible: FloatingCamera.live
        transform: Scale {
            origin.x: face.width / 2 - video.x
            xScale: face.settings.mirror ? -1 : 1
        }
        layer.enabled: face.tuned
        layer.effect: MultiEffect {
            autoPaddingEnabled: false
            brightness: face.settings.brightness * 0.5
            contrast: face.settings.contrast
            saturation: face.settings.saturation
        }
    }

    Component.onDestruction: {
        FloatingCamera.live = false;
        FloatingCamera.problem = "";
    }

    Loader {
        id: loader

        active: Cameras.list.length > 0
        source: Cameras.fake !== "" ? "source/ClipSource.qml" : "source/CameraSource.qml"
        onLoaded: {
            face.camera.output = video;
            face.camera.device = Qt.binding(() => Cameras.resolved(face.settings.device));
            face.camera.quality = Qt.binding(() => face.settings.quality);
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: face.failed
        onTriggered: face.camera?.retry()
    }

    Binding {
        target: FloatingCamera
        property: "problem"
        value: Cameras.list.length === 0 ? "missing" : face.failed ? "busy" : "" // i18n: not text
    }
    Binding {
        target: FloatingCamera
        property: "live"
        value: FloatingCamera.problem === "" && video.sourceRect.width > 0
    }
}
