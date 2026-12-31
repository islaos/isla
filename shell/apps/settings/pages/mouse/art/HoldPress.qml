// "Hold to try": the cap follows the hold, 600 ms down and 220 ms back, and the loop takes over 400 ms later.
import QtQuick
import qs.services.state

// `from` is where the cap stands as the press starts. Under reduced motion
// nothing moves and a hold only turns it accent.
QtObject {
    id: hold

    property real from: 0
    property real max: 10
    property int actuation: 1
    property int rapidTrigger: 0

    property real travel: 0
    property bool hit: false
    property bool holding: false
    readonly property bool trying: holding || rise.running || rest.running

    function press() {
        if (holding)
            return;
        travel = from;
        rise.stop();
        rest.stop();
        lift.stop();
        holding = true;
        if (Theme.reducedMotion) {
            hit = true;
            return;
        }
        drop.start();
        click.restart();
    }

    function release() {
        if (!holding)
            return;
        drop.stop();
        click.stop();
        if (Theme.reducedMotion) {
            hit = false;
        } else {
            rise.start();
            rest.restart();
            lift.restart();
        }
        holding = false;
    }

    // Enter from the hub keys sends no release: a short hold.
    function tap() {
        press();
        brief.restart();
    }

    readonly property NumberAnimation drop: NumberAnimation {
        target: hold
        property: "travel"
        to: hold.max
        duration: 600
    }
    readonly property NumberAnimation rise: NumberAnimation {
        target: hold
        property: "travel"
        to: 0
        duration: 220
        easing.type: Easing.OutCubic
    }
    readonly property Timer rest: Timer {
        interval: 400
    }
    readonly property Timer click: Timer {
        interval: hold.actuation * 60
        onTriggered: hold.hit = true
    }
    readonly property Timer lift: Timer {
        interval: Math.min(220, hold.rapidTrigger * 25)
        onTriggered: hold.hit = false
    }
    readonly property Timer brief: Timer {
        interval: 700
        onTriggered: hold.release()
    }
}
