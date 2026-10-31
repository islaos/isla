// Isla.Wallpaper's shader wallpaper: the shaders' one file importing Isla.Wallpaper (with Isla.Wave's ShaderClock), compiled by URL in ShaderKit so a missing module costs the moving wallpapers alone.
import QtQuick
import Isla.Wallpaper
import Isla.Wave
import qs.services.wallpaper

// A built-in shader (`name`, Shaders) in light or dark colors, its time
// stepped by ShaderClock through its window's WindowClock while
// `playing`, never on Qt's animation timer, at Wallpaper.shaderSpeed
// times its own pace (the wallpaper and the picker's tiles alike).
// Opaque: no blending, the slot's opacity reaches it as qt_Opacity.
// `smoothColors` fades a light and dark switch with the theme (360 ms; a
// poster grabs at once and keeps it off). poster() writes this item, as it
// is now, into the posters cache (PosterWriter).
ShaderEffect {
    id: fx

    property string name
    property bool dark: false
    property bool playing: false
    // Steps a second, 0 for every refresh of the display (ShaderClock).
    property real rate: 30
    property bool smoothColors: false
    property real time: 0
    readonly property real fps: clock.fps
    readonly property var colors: Shaders.colors(name, dark)
    property color c0: colors[0]
    property color c1: colors[1]
    property color c2: colors[2]
    property color c3: colors[3]
    property real aspect: height > 0 ? width / height : 1
    // Rounded corners drawn by the shader itself (the picker's tiles, 14);
    // 0 is the whole rectangle, opaque and unblended (the wallpaper).
    property real radius: 0
    readonly property size size: Qt.size(width, height)
    // Qt's default fragment shader, in place until `name` is set (a
    // Loader sets it just after creating this), samples `source`.
    readonly property var source: null

    signal posterSaved(string key, string path)
    signal posterFailed(string key)

    function poster(key, size) {
        writer.save(fx, key, size);
    }

    // Back to time 0, the poster's picture.
    function rewind() {
        clock.reset();
    }

    fragmentShader: name !== "" ? Shaders.url(name) : ""
    blending: radius > 0

    Behavior on c0 {
        enabled: fx.smoothColors

        ColorAnimation {
            duration: 360
        }
    }
    Behavior on c1 {
        enabled: fx.smoothColors

        ColorAnimation {
            duration: 360
        }
    }
    Behavior on c2 {
        enabled: fx.smoothColors

        ColorAnimation {
            duration: 360
        }
    }
    Behavior on c3 {
        enabled: fx.smoothColors

        ColorAnimation {
            duration: 360
        }
    }

    ShaderClock {
        id: clock

        target: fx
        running: fx.playing
        rate: fx.rate
        speed: Wallpaper.shaderSpeed
    }

    PosterWriter {
        id: writer

        onSaved: (key, path) => fx.posterSaved(key, path)
        onFailed: key => fx.posterFailed(key)
    }
}
