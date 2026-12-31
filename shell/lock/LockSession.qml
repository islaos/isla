pragma ComponentBehavior: Bound

// The session lock: a surface on every screen (one added while locked gets its own), logind's locked hint once the compositor confirms them all, and the unlock: the card shrinks into the island, the lock ends, the process exits with the code its supervisor reads.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services.i18n
import qs.services.lock
import qs.services.state

// ext-session-lock (WlSessionLock) locks as this starts. `secure` comes
// once the compositor has every output covered; only then is logind's
// LockedHint set (LockHint), which the island's Suspend waits on. A right
// password (LockAuth.succeeded) plays the leaving motion (`leaving`: the
// card shrinks back to the resting pill and its content fades, as the
// island closes a card), then unlocks and exits.
// Exit codes, for the supervisor (modules/lock/isla-lock-session.sh),
// which also clears the hint: 10 unlocked by the user; 3 the compositor
// refused the lock (another locker holds it, or no ext-session-lock); 4
// the compositor ended a lock it had confirmed. Every other way out (a
// crash, a kill, `qs kill`, which exits 0) leaves the compositor locked,
// and the supervisor starts the lock screen again, which takes it over
// (Hyprland's misc:allow_session_lock_restore).
Scope {
    id: root

    // The card's state on every screen: out while it leaves (dev hooks
    // play it too, without unlocking).
    property bool leaving: false
    property bool unlocking: false
    property bool wasSecure: false
    // Every screen's surface (dev frame counts); a surface's screen can
    // change as monitors come and go, so it is looked up by name live.
    property var surfaces: []
    readonly property var screenNames: surfaces.map(s => s.screenName).filter(n => n !== "")
    readonly property bool secure: lock.secure
    readonly property int leaveMs: Theme.reducedMotion ? 140 : 420

    function register(surface) {
        if (!surfaces.includes(surface))
            surfaces = surfaces.concat([surface]);
    }

    function unregister(surface) {
        surfaces = surfaces.filter(s => s !== surface);
    }

    function surfaceOn(name) {
        return surfaces.find(s => s.screenName === name) ?? null;
    }

    function unlock() {
        if (unlocking)
            return;
        unlocking = true;
        leaving = true;
        leave.restart();
    }

    // The lock is gone: ours (unlocked) or the compositor's doing.
    function finish() {
        if (unlocking) {
            Qt.exit(10);
            return;
        }
        console.warn("isla-lock: the compositor ended the lock" + (wasSecure ? "" : " before it was up (another locker, or no ext-session-lock)")); // i18n: not text
        Qt.exit(wasSecure ? 4 : 3);
    }

    Component.onCompleted: {
        LockAuth.begin();
        LockResume.watch();
        // The saved language; English without Isla.I18n, the lock unaffected.
        I18n.start();
    }

    WlSessionLock {
        id: lock

        locked: true
        onSecureChanged: if (lock.secure) {
            root.wasSecure = true;
            LockHint.set(true);
            upMarker.setText(String(Quickshell.processId));
        }
        onLockedChanged: if (!lock.locked)
            root.finish()

        surface: Component {
            LockSurface {
                session: root
            }
        }
    }

    // The supervisor's watchdog: this file says the lock is up. A lock
    // screen that never writes it (its QML failed to load, it hangs) is
    // killed and started again (modules/lock/isla-lock-session.sh).
    FileView {
        id: upMarker

        path: Quickshell.env("XDG_RUNTIME_DIR") + "/isla-lock.up" // i18n: not text
        printErrors: false
    }

    Connections {
        target: LockAuth

        function onSucceeded() {
            root.unlock();
        }
    }

    // The leaving motion has played: the lock ends.
    Timer {
        id: leave

        interval: root.leaveMs
        onTriggered: lock.locked = false
    }
}
