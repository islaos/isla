// A window tile's snapshot: a non-live ShaderEffectSource that draws its source (the tile's capture) once per request into a texture of the tile's size in device pixels, mipmapped, and keeps it after the capture lets go.
import QtQuick
import qs.services.state

// Qt 6.11's non-live layer (QSGRhiLayer) draws only when asked
// (scheduleUpdate) and keeps its texture while its source item stays,
// sized, even with nothing left in it; the source never draws itself
// (hideSource). A new one grabs once on its own first frame
// (QQuickShaderEffectSource starts with a pending grab): that completion
// only primes it (`primed`), and every completion after it is a grab
// someone asked for (`grabbed`). Always drawn, so the layer is processed:
// the tile's cover hides it until a grab of the window has landed.
ShaderEffectSource {
    id: layer

    // The tile's size in interface pixels.
    property real tileWidth: 0
    property real tileHeight: 0
    property bool primed: false
    readonly property real k: Theme.ui * Screen.devicePixelRatio

    signal grabbed

    anchors.fill: parent
    hideSource: true
    live: false
    recursive: false
    mipmap: true
    smooth: true
    textureSize: Qt.size(Math.max(1, Math.ceil(tileWidth * k)), Math.max(1, Math.ceil(tileHeight * k)))
    onScheduledUpdateCompleted: {
        if (primed)
            grabbed();
        else
            primed = true;
    }
}
