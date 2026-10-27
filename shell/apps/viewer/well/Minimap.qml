// Isla Viewer's minimap while zoomed past fit: the whole picture (at most 192 x 108, its own ratio) in a 4 padded overlay tile with the part in view framed, a press in it moving the view there.
import QtQuick
import QtQuick.Effects
import qs.apps.viewer.native
import qs.apps.viewer.parts
import qs.services.state

// ViewMinimap draws the picture from the ViewImage's texture (no copy),
// dims what is out of view and frames the view (2 px, `frameColor`), all
// from the port in C++; nothing here follows the pan. Tile radius 14,
// picture radius 10 (the tile's overlay ring over its corners), the
// island's shadow. Shown only while `port.zoomed`.
Item {
    id: map

    property var port: null
    property var source: null

    readonly property real ratio: source && source.imageHeight > 0 ? source.imageWidth / source.imageHeight : 16 / 9
    readonly property int mapWidth: Math.round(Math.min(192, 108 * ratio))
    readonly property int mapHeight: Math.round(Math.min(108, 192 / ratio))
    readonly property bool shown: port !== null && source !== null && port.zoomed

    width: mapWidth + 8
    height: mapHeight + 8
    opacity: shown ? 1 : 0
    // Not `opacity > 0`: that binding would run on every frame of the fade.
    visible: shown || fade.running

    Behavior on opacity {
        NumberAnimation {
            id: fade

            duration: Theme.reducedMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: 14
        blur: 24
        offset.y: 8
        color: Theme.shadow
    }
    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.overlay
    }

    Loader {
        id: picture

        x: 4
        y: 4
        width: map.mapWidth
        height: map.mapHeight
        active: ViewerKit.ok && map.visible
        sourceComponent: ViewerKit.minimap
        onLoaded: {
            item.port = Qt.binding(() => map.port);
            item.source = Qt.binding(() => map.source);
            item.frameColor = "#ffffff";
            item.dimColor = Qt.binding(() => Qt.alpha(Theme.overlay, 0.55));
        }
    }
    Item {
        x: 4
        y: 4
        width: map.mapWidth
        height: map.mapHeight

        CornerRing {
            corner: 10
            band: 4
            ground: Theme.overlay
        }
    }
}
