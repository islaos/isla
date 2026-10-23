// A hover, press or on-state fill laid over a surface, faded in by opacity so its fade never passes through a colour darker or lighter than its ends.
import QtQuick
import qs.services.state

// Qt animates a colour's four channels apart: between two colours that
// differ in alpha and in RGB (an opaque surface and a translucent ink fill,
// or anything and "transparent", which is black at alpha 0) the frames in
// between are darker or lighter than both ends. This fill never animates
// its colour, only its opacity, which the GPU blends as drawn.
//
// - `color`: the token it shows (Theme.fillHover, fillPress, an on-state's
//   accent over a switch track).
// - `under`: the translucent fill of the same hue its parent already draws,
//   if any; the fill then tops it up so the two read as `color`.
// - `on`: hovered, pressed or on; the fill fades in and out with it.
// - `duration`: the fade, 140 ms OutCubic.
// - `instant`: no fade (presses); reduced motion never fades either.
// - `radius`: the corners of what it lights.
// - Geometry: it fills its parent unless given other anchors (anchors.fill
//   another item, or anchors.margins inside the parent).
Item {
    id: fill

    property color color
    property color under: "transparent"
    property bool on: false
    property real radius: 0
    property int duration: 140
    property bool instant: false

    anchors.fill: parent
    opacity: on ? 1 : 0
    visible: opacity > 0.001

    Rectangle {
        anchors.fill: parent
        radius: fill.radius
        // Over `under` (alpha u) a layer of alpha a reads as
        // 1 - (1 - u)(1 - a): the token's own alpha when
        // a = 1 - (1 - token) / (1 - u).
        color: Qt.alpha(fill.color, Math.max(0, 1 - (1 - fill.color.a) / (1 - fill.under.a)))
    }

    Behavior on opacity {
        enabled: !Theme.reducedMotion && !fill.instant

        NumberAnimation {
            duration: fill.duration
            easing.type: Easing.OutCubic
        }
    }
}
