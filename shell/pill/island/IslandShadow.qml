// The island's shadows: the open island's, and the resting pill's own in themes that light it.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.ui

// Both follow the body; they trade places as it opens (IslaShape.openness).
// The resting one only draws where the theme gives it a color (Light: a
// soft shadow sets the light pill off a light wallpaper).
Item {
    id: shadows

    required property IslaShape shape

    anchors.fill: parent

    RectangularShadow {
        x: shadows.shape.x + shadows.shape.shoulder
        width: shadows.shape.bodyWidth
        height: shadows.shape.bodyHeight
        radius: shadows.shape.clampedRadius
        blur: 28
        offset.y: 8
        color: Theme.shadow
        opacity: shadows.shape.openness
    }

    RectangularShadow {
        x: shadows.shape.x + shadows.shape.shoulder
        width: shadows.shape.bodyWidth
        height: shadows.shape.bodyHeight
        radius: shadows.shape.clampedRadius
        blur: 16
        offset.y: 4
        color: Theme.restShadow
        opacity: 1 - shadows.shape.openness
        visible: Theme.restShadow.a > 0.002
    }
}
