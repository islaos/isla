pragma ComponentBehavior: Bound

// Plays the mock's cx-rise on its content: in from 6 px lower, transparent and blurred, over 300 ms.
import QtQuick
import QtQuick.Effects
import qs.services.state

// Call play() when the content changes (a card's step, a note appearing).
// Under reduced motion it does nothing.
Item {
    id: rise

    property int duration: 300
    property real progress: 1

    function play() {
        if (Theme.reducedMotion)
            return;
        tween.stop();
        progress = 0;
        tween.start();
    }

    opacity: progress
    transform: Translate {
        y: 6 * (1 - rise.progress)
    }

    NumberAnimation {
        id: tween

        target: rise
        property: "progress"
        from: 0
        to: 1
        duration: rise.duration
        easing.type: Easing.OutCubic
    }

    layer.enabled: progress < 0.999
    layer.effect: MultiEffect {
        blurEnabled: true
        blurMax: 8
        blur: (1 - rise.progress) * 0.5
    }
}
