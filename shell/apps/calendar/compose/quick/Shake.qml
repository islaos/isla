// A short sideways shake on its target's x translate, played when Add is refused. Reduced motion keeps the target still.
import QtQuick
import qs.services.state

SequentialAnimation {
    id: shake

    required property Translate target

    NumberAnimation {
        target: shake.target
        property: "x"
        to: Theme.reducedMotion ? 0 : -4
        duration: 80
        easing.type: Easing.InOutSine
    }
    NumberAnimation {
        target: shake.target
        property: "x"
        to: Theme.reducedMotion ? 0 : 4
        duration: 160
        easing.type: Easing.InOutSine
    }
    NumberAnimation {
        target: shake.target
        property: "x"
        to: 0
        duration: 80
        easing.type: Easing.InOutSine
    }
}
