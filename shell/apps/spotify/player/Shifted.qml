// A Reveal whose rows below the lyric strip move with it, 300 ms OutCubic (instant under reduced motion).
import QtQuick
import qs.services.state
import qs.ui

Reveal {
    Behavior on y {
        enabled: !Theme.reducedMotion
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }
}
