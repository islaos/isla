// The pairing card's guard: nothing answers until 600 ms pass with no key or press, Space never presses a button, and a click gives a device-started card the keyboard.
import QtQuick

// Keys meant for another window must never answer the card. Until `armed`
// every key and press only restarts the wait (it never reaches Decline,
// Accept or the field, and a press's release is this area's too); Esc
// always asks to decline; once armed the other keys (never Space) go on as
// `forwarded`. `armedNow` fires as it arms, for the card to clear the field
// and the keyboard ring. Any click marks `clicked`.
Item {
    id: guard

    readonly property alias armed: arm.armed
    property bool clicked: false

    signal declined
    signal forwarded(var event)
    signal armedNow

    function disarm() {
        arm.disarm();
    }

    function focusKeys() {
        gate.forceActiveFocus();
    }

    function pressed(event) {
        if (event.key === Qt.Key_Escape)
            declined();
        else if (!armed)
            disarm();
        else if (event.key !== Qt.Key_Space)
            return forwarded(event);
        event.accepted = true;
    }

    Timer {
        id: arm

        property bool armed: false

        function disarm() {
            armed = false;
            restart();
        }

        interval: 600
        onTriggered: {
            armed = true;
            guard.armedNow();
        }
    }

    // Holds the card's keys (HubKeys only decides what they do), so every
    // key passes the arming and Space checks first.
    Item {
        id: gate

        Keys.onPressed: event => guard.pressed(event)
    }

    // Over everything on the card, seeing every press first.
    MouseArea {
        anchors.fill: parent
        z: 1
        onPressed: mouse => {
            guard.clicked = true;
            mouse.accepted = !guard.armed;
            if (!guard.armed)
                guard.disarm();
        }
    }
}
