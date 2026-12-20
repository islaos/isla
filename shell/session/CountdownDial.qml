// The countdown's ring with the action's glyph inside, revealed at the top of the card.
import QtQuick
import qs.services.state
import qs.ui

Reveal {
    id: dial

    // "poweroff", "reboot" or "logout".
    property string action: "poweroff"

    // Starts the ring over `left` of `total` ms, or stops it.
    function run(left, total) {
        ring.run(left, total);
    }

    function stop() {
        ring.stop();
    }

    width: 72
    height: 72
    fromScale: 0.96

    CountdownRing {
        id: ring

        glyph: dial.action === "logout" ? Theme.glyph.logout : dial.action === "reboot" ? Theme.glyph.restart : Theme.glyph.power
    }
}
