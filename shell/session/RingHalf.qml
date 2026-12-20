// One half of the countdown ring, rendered once into a layer so turning it is only a transform.
import QtQuick
import qs.services.state

// A full-size (72 px) item showing one half of the ring (`side` 0 the
// left, 1 the right), rendered once into a layer so turning it is only
// a transform.
Item {
    id: half

    property int side: 0

    width: 72
    height: 72
    layer.enabled: true
    layer.smooth: true

    Item {
        x: half.side * 36
        width: 36
        height: 72
        clip: true

        Rectangle {
            x: -half.side * 36
            width: 72
            height: 72
            radius: 36
            color: "transparent"
            border.width: 4
            border.color: Theme.accent
        }
    }
}
