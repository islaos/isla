// One of a wallpaper layer's two slots: an image decoded at the output's size, a shader wallpaper or a video wallpaper; `ready` once it can be shown.
import QtQuick
import qs.services.state
import qs.services.wallpaper
import qs.wallpaper.shader
import qs.wallpaper.video
import "../apps/files/core/format.js" as Format

// `source` is a path (its URL encoded: # ? % in names), "shader:<name>" or
// a video's path. An image decodes off the GUI thread at `sourceSize`,
// cropped to fill, only once `sized`. A shader is NativeShader through
// ShaderKit (only when Isla.Wallpaper loaded), ready once compiled; its
// clock runs while `playing`. A video is NativeVideo through VideoKit,
// ready once its first frame is on screen; its player runs while
// `playing`, and its first frame becomes the poster (`posterReady`).
// Empty, it holds nothing.
Item {
    id: slot

    property string source
    property bool sized: false
    property size sourceSize
    property bool playing: false
    property real rate: 30

    readonly property string shader: Shaders.nameOf(source)
    readonly property bool video: shader === "" && Videos.isVideo(source)
    // The loaded NativeShader or NativeVideo, untyped: they come by URL.
    readonly property var fx: effect.item
    readonly property var movie: film.item
    // A shader compiles on its first frame, which an opacity of 0 never
    // draws: ready unless it failed (Error), the .qsb being built in.
    readonly property bool ready: shader !== "" ? (fx !== null && fx.status !== ShaderEffect.Error) : video ? (movie !== null && movie.hasFrame) : image.status === Image.Ready
    readonly property real fps: fx ? fx.fps : movie && movie.status === "playing" ? movie.fps : 0
    // What decodes the video ("gpu", "cpu"), "" otherwise.
    readonly property string part: movie ? movie.decoderUsed : ""
    // Its player runs without the systemd scope's caps.
    readonly property bool unlimited: movie ? movie.status === "playing" && !movie.limited : false

    signal posterReady(string source, string path)

    anchors.fill: parent

    // A new source gets a new video item: the old one goes with whatever it
    // was doing, a poster grab of its first frame included (PosterWriter
    // drops a job whose item is destroyed), so no grab outlives its source.
    onSourceChanged: {
        film.active = false;
        film.active = Qt.binding(() => slot.video && slot.sized && VideoKit.ok);
    }

    Image {
        id: image

        anchors.fill: parent
        source: slot.shader === "" && !slot.video && slot.source !== "" && slot.sized ? Format.fileUrl(slot.source) : ""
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

    Loader {
        id: film

        anchors.fill: parent
        // Only at the output's size: the frames are drawn at it.
        active: slot.video && slot.sized && VideoKit.ok
        // VideoKit (and Isla.Wallpaper's dlopen) only once a video is wanted.
        sourceComponent: slot.video && slot.sized && VideoKit.ok ? VideoKit.video : null
        onLoaded: {
            // Set once: the item lives for one source.
            item.source = slot.source;
            item.playing = Qt.binding(() => slot.playing);
            item.decoder = Qt.binding(() => Videos.decoder);
            item.cap30 = Qt.binding(() => Videos.cap30);
            const movie = slot.movie;
            movie.posterSaved.connect((key, path) => slot.posterReady(movie.source, path));
        }
    }
}
