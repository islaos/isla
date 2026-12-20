// The ear's clock: the entry steps, the 4 s hold counted while nobody points at it, and the frozen dev pose.
import QtQuick

Item {
    id: line

    required property var ear

    function stop() {
        steps.stop();
    }

    function restart() {
        steps.restart();
    }

    // Dev frames (isladevbubble earPose), the mock's frozen ear: "enter"
    // (offset 0.45 of the way behind the edge, scale 0.9, ink 0.3, tether
    // 0.75) or "exit" (0.35, 0.9, 0.3, 0.8).
    function freeze(pose) {
        ear.frozen = true;
        steps.stop();
        if (pose === "exit")
            ear.phase = "out";
        const at = pose === "exit" ? [0.35, 0.9, 0.3, 0.8] : [0.45, 0.9, 0.3, 0.75];
        const all = [ear.o, ear.s, ear.ink, ear.tether];
        for (let i = 0; i < all.length; i++) {
            all[i].snap();
            all[i].value = i === 0 ? ear.hiddenAt * at[0] : at[i];
        }
    }

    // The entry's steps: the neck thins from 60 ms, the content fades in
    // from 100 ms, the hold starts at 520 ms.
    Timer {
        id: steps

        property int step: 0

        interval: 60
        onTriggered: {
            if (line.ear.phase !== "in" || line.ear.frozen)
                return;
            if (step === 0) {
                line.ear.tether.target = 0;
                step = 1;
                interval = 40;
                start();
            } else if (step === 1) {
                line.ear.ink.target = 1;
                step = 2;
                interval = 420;
                start();
            } else {
                line.ear.phase = "hold";
            }
        }
    }

    // The 4 s hold, counted while the pointer is off it and no call rings:
    // a Timer for what is left, settled when the count pauses.
    readonly property bool counting: ear.phase === "hold" && !ear.frozen && !ear.hovered && !ear.entry.ring
    property real countStart: 0
    onCountingChanged: {
        if (counting) {
            countStart = Date.now();
            hold.interval = Math.max(0, 4000 - ear.held);
            hold.start();
        } else if (hold.running) {
            hold.stop();
            ear.held += Date.now() - countStart;
        }
    }

    Timer {
        id: hold

        onTriggered: line.ear.deck.bubbles.dropEar(line.ear.key)
    }
}
