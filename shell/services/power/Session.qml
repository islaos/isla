pragma Singleton

// The session actions: Lock through the current locker, Suspend once the lock is up, and Log out, Restart and Shut down behind a 10 s countdown, all through logind (isla-system).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.island
import qs.services.state
import "parts"

// HANDOFF "Slice 4". lock() is the one place that knows the locker:
// isla-lock when modules.isla.lock is on (ISLA_LOCKER, its path), else
// logind's LockSession("auto") through busctl (the user's display
// session, as the island runs in a user unit outside it), for whatever
// locker the host runs instead.
// ask() starts a countdown (`action` "logout", "reboot" or "poweroff") on
// a monitor; at its deadline now() asks isla-system to call logind
// (packages/isla-system/PROTOCOL.md, "Session"). The card owns the go
// ahead: the deadline only runs while a SessionView shows the countdown
// (`cardShown`), and a countdown whose card is covered (the pairing card)
// or never shows (no island on that monitor) is cancelled, so nothing
// runs with no card on screen. Once the call is out (`running`) nothing
// cancels it, and a reply for an older call is ignored (`call`). A failed
// call keeps the card up with logind's words in `error`.
// Suspend locks first, so the machine wakes up locked (unless Lock
// before sleep is off, IdleSettings: then it sleeps as is). With isla-lock it
// waits for a live lock: logind's LockedHint (IslaSystem.locked), which
// isla-lock sets once the compositor covered every screen and its
// supervisor clears as a lock starts and ends, either rising from false
// after this asked for the lock, or already true while the supervisor
// holds its flock (a lock up before the request; the probe runs before
// lock() is asked, so it never sees this request's own lock starting). A
// hint left true by a lock that is gone never passes. Nothing within
// `lockWait` ms fails closed: the machine stays awake. Another locker
// has no such report, so there the suspend goes on once busctl exits
// 0 (logind asked the locker to lock).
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
    property int calls: 0
    readonly property int lockWait: locking.lockWait
    property alias suspending: locking.suspending
    property alias sawUnlocked: locking.sawUnlocked
    readonly property string islaLocker: locking.islaLocker
    readonly property var defaultLock: locking.defaultLock
    property alias lockCommand: locking.lockCommand

    function lock() {
        locking.lock();
    }

    function suspend() {
        locking.suspend();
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
            reply(false, qsTrId("power.session.islaSystemIsNotRunning"));
            return;
        }
        IslaSystem.request("session", {
            action: a
        }, (ok, code, message) => reply(ok, message || String(code)));
    }

    SessionLock {
        id: locking

        session: root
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
}
