// Isla Viewer's folder strip layer: the strip docked under the well or floating on it, with the floating one's shadow and fade.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.apps.viewer.strip
import qs.ui

// `frame` is the viewer's frame, `body` the item the well sits in, `well`
// the media well and `spring` the docked strip's spring value. The
// floating strip fades here; the docked one fades on its spring.
Item {
    id: layer

    required property var frame
    required property var body
    required property var well
    required property real spring
    readonly property alias hovered: strip.hovered

    opacity: frame.stripDocked || frame.stripFloating ? 1 : 0
    // Not `opacity > 0`: that binding would run on every frame.
    visible: frame.stripBelow || frame.stripFloating || stripFade.running

    Behavior on opacity {
        NumberAnimation {
            id: stripFade

            duration: Theme.reducedMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    RectangularShadow {
        x: strip.x
        y: strip.y
        width: strip.width
        height: strip.height
        visible: !layer.frame.stripBelow
        radius: 22
        blur: 24
        offset.y: 8
        color: Theme.shadow
    }
    FolderStrip {
        id: strip

        x: layer.frame.stripBelow ? 0 : 12
        y: layer.frame.stripBelow ? layer.body.height - 80 : layer.well.height - 92
        width: layer.body.column - (layer.frame.stripBelow ? 0 : 24)
        height: 80
        ground: layer.frame.stripBelow ? Theme.raised : Theme.overlay
        visible: !layer.frame.stripBelow || layer.spring > 1
        opacity: layer.frame.stripBelow ? Math.min(1, layer.spring / 92) : 1
    }
}
