pragma Singleton

// The session actions: Lock through the current locker, Suspend after it, and Log out, Restart and Shut down behind a 10 s countdown, all through logind (isla-system).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.island
import qs.services.state

// HANDOFF "Slice 4". lock() is the one place that knows the locker: today
// Noctalia's (`noctalia msg session lock`), isla-lock once slice 14 lands.
// ask() starts a countdown (`action` "logout", "reboot" or "poweroff") on
// a monitor; at its deadline now() asks isla-system to call logind
// (packages/isla-system/PROTOCOL.md, "Session"). The card owns the go
// ahead: the deadline only runs while a SessionView shows the countdown
// (`cardShown`), and a countdown whose card is covered (the pairing card)
// or never shows (no island on that monitor) is cancelled, so nothing
// runs with no card on screen. Once the call is out (`running`) nothing
// cancels it, and a reply for an older call is ignored (`call`). A failed
// call keeps the card up with logind's words in `error`. Suspend runs only
// after the locker command exits 0: best effort, since that command only
// asks the locker to lock (slice 14 waits for the lock itself).
Singleton {
    id: root

    readonly property int seconds: 10
    // The countdown on screen: its action, monitor and deadline (ms).
    property string action: ""
    property string screen: ""
    property real deadline: 0
    property bool running: false
    property string error: ""
    // A SessionView shows the countdown (its Binding sets this).
    property bool cardShown: false
    property bool cardSeen: false
    property bool suspending: false
    property int calls: 0
    // The command lock() runs (shell/dev swaps it for a test locker).
    property var lockCommand: ["noctalia", "msg", "session", "lock"]

    function lock() {
        if (!locker.running)
            locker.running = true;
    }

    // Locks first, so the machine wakes up locked.
    function suspend() {
        suspending = true;
        lock();
    }

    function sleepNow() {
        call("suspend", (ok, message) => {
            if (!ok)
                console.warn("session: suspend failed:", message);
        });
    }

    function ask(a, screenName) {
        if (!["logout", "reboot", "poweroff"].includes(a) || action !== "")
            return;
        screen = screenName || IslaState.targetScreen("");
        error = "";
        running = false;
        cardSeen = false;
        deadline = Date.now() + seconds * 1000;
        action = a;
        unseen.restart();
    }

    // Nothing to cancel once the call is out.
    function cancel() {
        if (running)
            return;
        action = "";
        error = "";
        unseen.stop();
    }

    // The countdown's action, at once (the card's "{Action} now", or 0 s).
    function now() {
        if (action === "" || running)
            return;
        running = true;
        error = "";
        call(action, (ok, message) => {
            running = false;
            if (ok)
                action = "";
            else
                error = message;
        });
    }

    // `done` runs only for the newest call: a late reply never touches a
    // countdown started after it.
    function call(a, done) {
        const id = ++calls;
        const reply = (ok, message) => {
            if (id === root.calls)
                done(ok, message);
        };
        if (!IslaSystem.available) {
            reply(false, "isla-system is not running.");
            return;
        }
        IslaSystem.request("session", {
            action: a
        }, (ok, code, message) => reply(ok, message || String(code)));
    }

    onCardShownChanged: {
        if (cardShown)
            cardSeen = true;
        else if (cardSeen && action !== "")
            cancel();
    }

    // The scrim behind the countdown card, on its monitor. The card holds
    // the island's focus grab, and a click on the scrim ends the grab,
    // which cancels the countdown: the scrim answers no click itself.
    ScrimHold {
        active: root.action !== ""
        screen: root.screen
        catches: false
    }

    Timer {
        interval: Math.max(1, root.deadline - Date.now())
        running: root.action !== "" && root.cardShown && root.error === "" && !root.running
        onTriggered: root.now()
    }

    // A countdown no card picked up (no island on that monitor) ends.
    Timer {
        id: unseen

        interval: 1500
        onTriggered: if (!root.cardSeen)
            root.cancel()
    }

    // The locker; a suspend goes on only once it exits 0 (it asked the
    // locker to lock). A failed start or exit leaves the machine awake.
    Process {
        id: locker

        command: root.lockCommand
        onExited: code => {
            const go = root.suspending && code === 0;
            if (root.suspending && !go)
                console.warn("session: the locker failed (exit " + code + "), not suspending");
            root.suspending = false;
            if (go)
                root.sleepNow();
        }
        onRunningChanged: if (!running && root.suspending && !exitTimer.running)
            exitTimer.restart()
    }

    // A locker that never started never exits: its suspend is dropped.
    Timer {
        id: exitTimer

        interval: 200
        onTriggered: if (root.suspending && !locker.running) {
            console.warn("session: the locker did not start, not suspending");
            root.suspending = false;
        }
    }
}
