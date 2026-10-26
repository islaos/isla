// One output's wallpaper on Hyprland's background layer: an image decoded once at the output's size, a shader or a video wallpaper, a change crossfaded on the GPU, and the moving wallpaper's poster.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services.state
import qs.services.wallpaper
import qs.wallpaper.shader
import qs.wallpaper.video

// Two slots (WallpaperSlot), each an image or a shader: the new source
// loads (an image off the GUI thread) into the slot that is not shown,
// then fades in over it with an opacity animation (the renderer blends,
// no script per frame); the old slot then lets it go, so at rest one
// decoded texture (about 15 MB at 1440p) or one shader per output stays.
// A shader's clock runs only in the front slot and only while
// WallpaperActivity says it plays: at about 30 fps by default, each step
// waking this window alone. A video plays in whichever slot holds the
// wanted source, from its preroll through the fade and after, so a pick
// starts one player (a stop in between would start a second, then a
// third as the fade ends). Decoded at the output's pixel size and
// cropped to fill it. Namespace `isla-wallpaper`: no blur, no layer
// animation (modules/hyprland.conf).
PanelWindow {
    id: wall

    required property ShellScreen modelData

    // The output's name and size, kept as they were once it goes away
    // (each reads itself), until Variants deletes this layer.
    readonly property string output: modelData ? modelData.name : output
    readonly property int outputWidth: modelData ? modelData.width : outputWidth
    readonly property int outputHeight: modelData ? modelData.height : outputHeight
    readonly property string path: Wallpaper.pathFor(output)
    readonly property var motion: Wallpaper.motionFor(output)
    // A shader or a video the module can draw, else the still (its
    // poster, or the image picked before it); a video the player refused
    // (Videos.broken) shows the still too. While a game runs
    // (WallpaperActivity's `stopped`) the moving wallpaper goes, its player
    // with its GPU memory, and its poster takes its place, so the game has
    // the GPU to itself.
    readonly property bool drawable: !!motion && (Shaders.nameOf(motion.source) !== "" ? ShaderKit.ok : Videos.isVideo(motion.source) && VideoKit.ok && !Videos.broken[motion.source])
    readonly property string source: drawable && !WallpaperActivity.stopped ? motion.source : path
    readonly property bool playing: WallpaperActivity.playing(output)
    // Wallpaper.shaderRate as ShaderClock takes it: 0 for the display's.
    readonly property real rate: Wallpaper.shaderRate === "display" ? 0 : Wallpaper.shaderRate
    // The rate the front slot's shader steps at or its video plays at
    // now, 0 while still; what decodes the video ("gpu", "cpu", "").
    readonly property real fps: front === 0 ? zero.fps : one.fps
    readonly property string part: front === 0 ? zero.part : one.part
    readonly property bool unlimited: zero.unlimited || one.unlimited
    // The QQuickWindow under the PanelWindow, for the dev frame timing
    // (isladevframes `wallpaper@<output>`).
    readonly property QtObject frames: zero.Window.window
    // The output's size in device pixels: the window's own ratio, which a
    // fractional scale (1.25) sets, never the screen's whole number.
    readonly property size pixels: Qt.size(Math.round(width * devicePixelRatio), Math.round(height * devicePixelRatio))
    // The window has the output's size: until then (0x0, then a default
    // while it maps) nothing decodes, since an empty size would decode the
    // file at full resolution and every step would decode it again.
    readonly property bool sized: width > 0 && Math.abs(width - outputWidth) < 1 && Math.abs(height - outputHeight) < 1
    // The slot on screen, 0 or 1.
    property int front: 0
    readonly property var slots: [zero, one]

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "isla-wallpaper"

    // A new source loads into the back slot, once per event turn: a pick
    // writes several state keys, and `source` may pass through values
    // in between. Back to the one on screen before the fade ends (Next
    // then Previous): the fade stops and the back slot empties, so the
    // front stays. A slot ready at once (a shader) fades in at once.
    onSourceChanged: Qt.callLater(wall.apply)

    function apply() {
        const back = slots[1 - front];
        fade.stop();
        back.opacity = 0;
        if (slots[front].source === source) {
            back.source = "";
            return;
        }
        back.z = 1;
        slots[front].z = 0;
        back.source = source;
        if (back.ready)
            loaded(back);
    }

    // The slot behind is ready with its own (still wanted) source: it
    // fades in, then becomes the front.
    function loaded(slot) {
        if (slot === slots[front] || slot.source !== source || fade.running)
            return;
        fade.target = slot;
        fade.duration = Theme.reducedMotion ? 0 : 600;
        fade.start();
    }

    function settled() {
        const old = slots[front];
        front = 1 - front;
        old.source = "";
    }

    Component.onCompleted: {
        zero.source = source;
        Wallpaper.register(output, wall);
    }
    Component.onDestruction: Wallpaper.unregister(output, wall)

    WallpaperSlot {
        id: zero

        sourceSize: wall.pixels
        sized: wall.sized
        playing: wall.playing && (wall.front === 0 && !fade.running || video && source === wall.source)
        rate: wall.rate
        onReadyChanged: if (ready)
            wall.loaded(zero)
        onPosterReady: (src, file) => Wallpaper.posterReady(wall.output, src, file)
    }
    WallpaperSlot {
        id: one

        sourceSize: wall.pixels
        sized: wall.sized
        opacity: 0
        playing: wall.playing && (wall.front === 1 && !fade.running || video && source === wall.source)
        rate: wall.rate
        onReadyChanged: if (ready)
            wall.loaded(one)
        onPosterReady: (src, file) => Wallpaper.posterReady(wall.output, src, file)
    }

    WallpaperPoster {
        output: wall.output
        source: wall.motion?.source ?? ""
        pixels: wall.pixels
        sized: wall.sized
    }

    NumberAnimation {
        id: fade

        property: "opacity"
        from: 0
        to: 1
        easing.type: Easing.OutCubic
        onFinished: wall.settled()
    }
}
