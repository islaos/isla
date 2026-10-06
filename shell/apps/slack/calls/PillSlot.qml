// A slot in the resting pill that opens to `extent` pixels: 320 ms from closed, 240 ms closing, 200 ms between widths.
import QtQuick

// A piece of the resting pill that slides open and shut, like the media
// slots: the pill counts `extent` (the width it settles at) so it springs
// to its final size while the slot eases there. Opening from nothing takes
// 320 ms, closing 240 ms, any other change (a wider form, a hover) 200 ms,
// all OutCubic. Content is clipped only while it moves, so a speaking ring
// may overhang the slot at rest.
Item {
    id: slot

    property real extent: 0

    width: 0
    clip: grow.running
    opacity: extent > 0 ? 1 : 0

    function resize() {
        grow.stop();
        grow.duration = slot.extent === 0 ? 240 : slot.width < 1 ? 320 : 200;
        grow.to = slot.extent;
        grow.start();
    }

    onExtentChanged: resize()
    Component.onCompleted: width = extent

    NumberAnimation {
        id: grow

        target: slot
        property: "width"
        easing.type: Easing.OutCubic
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }
}
