pragma ComponentBehavior: Bound

// The flying cover's art, drawn at `base` and scaled to the spring's size, with its shadow and offline grey.
import QtQuick
import QtQuick.Effects
import qs.ui
import qs.services.state

Item {
    id: art

    // Spring values: position, size and corner radius.
    property real sx: 0
    property real sy: 0
    property real size: 0
    property real radius: 0
    property real base: 72
    property string artKey: ""
    property real grey: 0

    objectName: "flyingCoverArt"
    x: sx
    y: sy
    width: base
    height: base
    transform: Scale {
        xScale: Math.max(0.01, art.size) / art.base
        yScale: Math.max(0.01, art.size) / art.base
    }

    RectangularShadow {
        anchors.fill: parent
        radius: art.radius * art.base / Math.max(1, art.size)
        blur: 18
        offset.y: 6
        color: Theme.shadow
    }

    CoverLayers {
        anchors.fill: parent
        key: art.artKey
        radius: art.radius * art.base / Math.max(1, art.size)
        opacity: 1 - 0.3 * art.grey
        layer.enabled: art.grey > 0.001
        layer.effect: MultiEffect {
            saturation: -art.grey
        }
    }
}
