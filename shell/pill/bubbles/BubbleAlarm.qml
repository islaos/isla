// A bubble's call for attention: the accent pulse while its glance asks for it (a finished timer, a meeting about to start).
import QtQuick
import qs.services.state

// The glance's def says when (`alert`, e.g. the timer done, the meeting
// from T-2 to T+3). SPEC 4.3: a 1.1 s accent pulse, which BubbleBody
// draws while `beating`; with `calming` (the timer) it stops after 12 s or
// once the card is opened, until the next alert. Reduced motion: a steady
// 2 px ring.
QtObject {
    id: alarm

    property var def: null
    property bool calming: false
    property bool opened: false
    // The bubble is on screen: the pulse only beats while it is seen.
    property bool seen: true

    readonly property bool asked: def !== null && def.alert === true
    property bool calm: false
    readonly property bool on: asked && !calm
    // The pulse runs: alerting, seen and not under reduced motion.
    readonly property bool beating: on && seen && !Theme.reducedMotion

    onAskedChanged: {
        calm = false;
        if (asked && calming)
            stopper.restart();
    }
    onOpenedChanged: {
        if (opened && asked && calming)
            calm = true;
    }

    readonly property Timer stopper: Timer {
        interval: 12000
        onTriggered: alarm.calm = true
    }
}
