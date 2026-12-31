// A moving wallpaper's poster for one output: the shader drawn once at time 0 at the output's size, never on screen, written to the posters cache and handed to Wallpaper.
import QtQuick
import qs.services.state
import qs.services.wallpaper
import qs.wallpaper.shader

// The poster is what the lock screen, matugen and a missing Isla.Wallpaper
// read in the moving wallpaper's place (wallpapers[output]). Its own
// NativeShader, its clock never running, so the picture is the same at
// every grab whatever the wallpaper on screen is doing; at opacity 0 the
// window never draws it, only the grab does. It exists only while a poster
// is missing: once the cache has the file (written now, or found from
// before), Wallpaper.posterReady and the item goes. A light and dark
// switch or a new size is a new key, so a new poster.
//
// One NativeShader per key, never changed after its grab is asked:
// grabToImage draws the item as it is at the window's next frame, so a
// key changing before that frame (Next twice, a switch while the window
// is unexposed) gets a fresh item, and the old grab, if it still lands,
// draws its own key's picture.
Item {
    id: poster

    required property string output
    property string source
    property size pixels
    property bool sized: false

    readonly property string name: Shaders.nameOf(source)
    readonly property string key: name !== "" && sized && ShaderKit.ok ? Shaders.posterKey(name, Theme.dark, pixels) : ""
    readonly property bool wanted: key !== "" && key !== done
    // The last key written or given up on.
    property string done: ""

    anchors.fill: parent
    opacity: 0

    // The loaded NativeShader, untyped: it comes by URL.
    readonly property var fx: still.item

    function saved(key, path) {
        if (key !== poster.key)
            return;
        Wallpaper.posterReady(output, source, path);
        done = key;
    }

    function failed(key) {
        if (key !== poster.key)
            return;
        console.warn("isla: no poster for " + source + " on " + output); // i18n: not text
        done = key;
    }

    // A new key drops the item (and its writer) and makes another.
    function reload() {
        still.active = false;
        still.active = wanted;
    }

    // A new pick (even of the shader picked before) asks again: the cache
    // answers at once when the file is there, and Wallpaper needs the path.
    onSourceChanged: done = ""
    onKeyChanged: Qt.callLater(reload)
    onWantedChanged: Qt.callLater(reload)
    Component.onCompleted: reload()

    Loader {
        id: still

        anchors.fill: parent
        active: false
        sourceComponent: poster.wanted && ShaderKit.ok ? ShaderKit.effect : null
        onLoaded: {
            // Set once, then grabbed.
            const fx = poster.fx;
            fx.name = poster.name;
            fx.dark = Theme.dark;
            fx.posterSaved.connect(poster.saved);
            fx.posterFailed.connect(poster.failed);
            fx.poster(poster.key, poster.pixels);
        }
    }
}
