pragma Singleton

// logind's LockedHint of the session, set through busctl once the compositor confirmed every screen locked; the island's Suspend waits on it, and the lock's supervisor clears it.
import QtQuick
import Quickshell
import Quickshell.Io

// The session is the caller's, or outside one (the lock runs in its own
// user unit) the user's display session: logind's GetSession("auto").
// Then Session.SetLockedHint(true), which logind allows the session's
// owner. Clearing it is the supervisor's (modules/lock/isla-lock-session.sh),
// after the lock screen ended for good, so a lock that dies mid-call never
// leaves it set behind an unlocked session. `sent` is what logind holds
// as far as this process knows.
Singleton {
    id: root

    property var sent: undefined
    property bool wanted: false
    property string path: ""

    function set(locked) {
        wanted = locked;
        next();
    }

    function next() {
        if (lookup.running || call.running || wanted === sent)
            return;
        if (path === "") {
            lookup.running = true;
            return;
        }
        call.value = wanted;
        call.running = true;
    }

    Process {
        id: lookup

        command: ["busctl", "--system", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "GetSession", "s", "auto"] // i18n: not text
        stdout: StdioCollector {
            onStreamFinished: {
                // `o "/org/freedesktop/login1/session/_32"`
                const m = text.match(/"([^"]+)"/);
                root.path = m ? m[1] : "";
            }
        }
        onExited: code => {
            if (code !== 0 || root.path === "") {
                console.warn("isla-lock: no logind session for the locked hint"); // i18n: not text
                return;
            }
            root.next();
        }
    }

    Process {
        id: call

        property bool value: false

        command: ["busctl", "--system", "call", "org.freedesktop.login1", root.path, "org.freedesktop.login1.Session", "SetLockedHint", "b", value ? "true" : "false"] // i18n: not text
        onExited: code => {
            if (code !== 0) {
                console.warn("isla-lock: logind refused the locked hint", value); // i18n: not text
                return;
            }
            root.sent = value;
            root.next();
        }
    }
}
