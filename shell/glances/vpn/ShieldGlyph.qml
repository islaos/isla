// The VPN's shield in the pill and the bubble: locked in the accent when on, dim when off, breathing while it connects.
import QtQuick
import qs.services.state
import qs.services.vpn
import qs.ui
import "words.js" as Words

Glyph {
    id: shield

    size: 15
    text: Words.shield(Vpn)
    color: Vpn.on ? Theme.accent : Vpn.busy ? Theme.ink : Theme.inkDim

    // Back to full once the state settles (the loop may stop mid fade).
    SequentialAnimation on opacity {
        running: Vpn.busy && shield.visible && !Theme.reducedMotion
        loops: Animation.Infinite
        onRunningChanged: if (!running)
            shield.opacity = 1

        NumberAnimation {
            to: 0.35
            duration: 600
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 1
            duration: 600
            easing.type: Easing.InOutSine
        }
    }
}
