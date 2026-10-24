pragma Singleton

// The session actions: Lock through the current locker, Suspend once the lock is up, and Log out, Restart and Shut down behind a 10 s countdown, all through logind (isla-system).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.island
import qs.services.state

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
    readonly property int lockWait: 8000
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
    // The hint was false at some point since this suspend asked to lock.
    property bool sawUnlocked: false
    property int calls: 0
    // isla-lock's path, empty while the host's own locker locks.
    readonly property string islaLocker: Quickshell.env("ISLA_LOCKER") ?? ""
    readonly property var defaultLock: islaLocker !== "" ? [islaLocker] : ["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "LockSession", "s", "auto"]
    // The command lock() runs (shell/dev swaps it for a test locker).
    property var lockCommand: defaultLock

    // isla-lock starts the lock in a user unit of its own, so the lock
    // outlives the island; it locks once even when asked twice.
    function lock() {
        if (islaLocker !== "")
            Quickshell.execDetached(lockCommand);
        else if (!locker.running)
            locker.running = true;
    }

    function suspend() {
        if (suspending)
            return;
        // Lock before sleep off (Settings, Lock and idle): it sleeps as is.
        if (islaLocker !== "" && !IdleSettings.lockBeforeSleep) {
            sleepNow();
            return;
        }
        suspending = true;
        if (islaLocker === "") {
            lock();
            return;
        }
        sawUnlocked = !IslaSystem.locked;
        lockTimeout.restart();
        if (IslaSystem.locked)
            probe.running = true;
        else
            lock();
    }

    function lockedThenSleep() {
        lockTimeout.stop();
        suspending = false;
        sleepNow();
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

    // The hint rose after this suspend asked for the lock: it is up.
    Connections {
        target: IslaSystem
        enabled: root.islaLocker !== "" && root.suspending

        function onLockedChanged() {
            if (!IslaSystem.locked)
                root.sawUnlocked = true;
            else if (root.sawUnlocked)
                root.lockedThenSleep();
        }
    }

    // The hint was already true: a lock is live only if its supervisor
    // holds the flock (exclusive; isla-lock's own check is shared, so it
    // never counts). Then lock() is asked anyway (it does nothing over a
    // live lock), and a lock that is gone has to rise again.
    Process {
        id: probe

        command: ["flock", "-n", "-s", (Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp") + "/isla-lock.lock", "true"]
        onExited: code => {
            if (!root.suspending)
                return;
            if (code !== 0 && IslaSystem.locked)
                root.lockedThenSleep();
            else
                root.lock();
        }
    }

    Timer {
        id: lockTimeout

        interval: root.lockWait
        onTriggered: if (root.suspending) {
            console.warn("session: the lock was not up after", root.lockWait, "ms, not suspending");
            root.suspending = false;
        }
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
