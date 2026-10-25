// One of a wallpaper layer's two slots: an image decoded at the output's size, or a shader wallpaper; `ready` once it can be shown.
import QtQuick
import qs.services.state
import qs.services.wallpaper
import qs.wallpaper.shader
import "../apps/files/core/format.js" as Format

// `source` is a path (its URL encoded: # ? % in names) or "shader:<name>".
// An image decodes off the GUI thread at `sourceSize`, cropped to fill,
// only once `sized`. A shader is NativeShader through ShaderKit (only
// when Isla.Wallpaper loaded), ready once compiled; its clock runs while
// `playing`. Empty, it holds nothing.
Item {
    id: slot

    property string source
    property bool sized: false
    property size sourceSize
    property bool playing: false
    property real rate: 30

    readonly property string shader: Shaders.nameOf(source)
    // The loaded NativeShader, untyped: it comes by URL.
    readonly property var fx: effect.item
    // A shader compiles on its first frame, which an opacity of 0 never
    // draws: ready unless it failed (Error), the .qsb being built in.
    readonly property bool ready: shader !== "" ? (fx !== null && fx.status !== ShaderEffect.Error) : image.status === Image.Ready
    readonly property real fps: fx ? fx.fps : 0

    anchors.fill: parent

    Image {
        id: image

        anchors.fill: parent
        source: slot.shader === "" && slot.source !== "" && slot.sized ? Format.fileUrl(slot.source) : ""
        sourceSize: slot.sourceSize
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
    }

    Loader {
        id: effect

        anchors.fill: parent
        active: slot.shader !== "" && ShaderKit.ok
        // ShaderKit (and Isla.Wallpaper's dlopen) only once a shader is wanted.
        sourceComponent: slot.shader !== "" && ShaderKit.ok ? ShaderKit.effect : null
        onLoaded: {
            item.name = Qt.binding(() => slot.shader);
            item.dark = Qt.binding(() => Theme.dark);
            item.playing = Qt.binding(() => slot.playing);
            item.rate = Qt.binding(() => slot.rate);
            item.smoothColors = Qt.binding(() => !Theme.reducedMotion);
        }
    }
}
