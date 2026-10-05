import QtQuick
import Quickshell.Widgets
import qs.services

// A rounded square image: album art, a notification's picture or an app
// icon. Until the image loads, or when there is none, a glyph stands in on
// a quiet fill so the tile keeps its place.
ClippingRectangle {
    id: tile

    property string source
    property string fallback: Theme.glyph.music
    property real size: 40
    // App icons sit inset on the fill; pictures fill the tile edge to edge.
    property bool icon: false
    readonly property bool loaded: image.status === Image.Ready

    implicitWidth: size
    implicitHeight: size
    radius: Math.round(size * 0.24)
    color: Theme.fill

    Glyph {
        anchors.centerIn: parent
        visible: !tile.loaded
        size: Math.round(tile.size * 0.46)
        color: Theme.inkDim
        text: tile.fallback
    }

    Image {
        id: image

        anchors.fill: parent
        anchors.margins: tile.icon ? Math.round(tile.size * 0.12) : 0
        source: tile.source
        sourceSize.width: Math.ceil(tile.size * 2)
        sourceSize.height: Math.ceil(tile.size * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
        opacity: tile.loaded ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }
}
