// Rounded square image (album art, app icon) with a glyph standing in until it loads.
import QtQuick
import Quickshell.Widgets
import qs.services.state

// A rounded square image: album art, a notification's picture or an app
// icon. Until the image loads, or when there is none, a glyph stands in on
// a quiet fill so the tile keeps its place.
ClippingRectangle {
    id: tile

    property string source
    property string fallback: Theme.glyph.music
    property real size: 40
    // App icons are tiles of their own (the Isla theme draws them so): once
    // one loads it takes the whole square, shape included, and the fill
    // steps aside. Pictures are cropped to the rounded tile.
    property bool icon: false
    readonly property bool loaded: image.status === Image.Ready
    readonly property bool bare: icon && loaded

    implicitWidth: size
    implicitHeight: size
    radius: bare ? 0 : Math.round(size * 0.24)
    color: bare ? "transparent" : Theme.fill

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
        source: tile.source
        // Icons are drawn at their exact size on screen (the interface
        // size included) so the vector stays crisp; pictures load at twice
        // it and mipmap down.
        sourceSize.width: tile.icon ? Math.ceil(tile.size * Theme.ui) : Math.ceil(tile.size * 2)
        sourceSize.height: tile.icon ? Math.ceil(tile.size * Theme.ui) : Math.ceil(tile.size * 2)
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
