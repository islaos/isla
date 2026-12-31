pragma ComponentBehavior: Bound

// The lock and the suspend behind it: lock() is the one place that knows the locker, and suspend() locks first so the machine wakes up locked, waiting for a live lock before it sleeps (fail closed after `lockWait` ms).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.island
import qs.services.state
import ".."

Scope {
    id: root

    // The Session singleton: its call() reaches logind through isla-system.
    required property var session

    readonly property int lockWait: 8000
    property bool suspending: false
    // The hint was false at some point since this suspend asked to lock.
    property bool sawUnlocked: false
    // isla-lock's path, empty while the host's own locker locks.
    readonly property string islaLocker: Quickshell.env("ISLA_LOCKER") ?? "" // i18n: not text
    readonly property var defaultLock: islaLocker !== "" ? [islaLocker] : ["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "LockSession", "s", "auto"] // i18n: not text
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
        session.call("suspend", (ok, message) => {
            if (!ok)
                console.warn("session: suspend failed:", message); // i18n: not text
        });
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

        command: ["flock", "-n", "-s", (Quickshell.env("XDG_RUNTIME_DIR") ?? "/tmp") + "/isla-lock.lock", "true"] // i18n: not text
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
            console.warn("session: the lock was not up after", root.lockWait, "ms, not suspending"); // i18n: not text
            root.suspending = false;
        }
    }

    // The locker; a suspend goes on only once it exits 0 (it asked the
    // locker to lock). A failed start or exit leaves the machine awake.
    Process {
        id: locker

        command: root.lockCommand
        onExited: code => {
            const go = root.suspending && code === 0;
            if (root.suspending && !go)
                console.warn("session: the locker failed (exit " + code + "), not suspending"); // i18n: not text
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
            console.warn("session: the locker did not start, not suspending"); // i18n: not text
            root.suspending = false;
        }
    }
}
