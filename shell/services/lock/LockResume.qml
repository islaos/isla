pragma Singleton

// The lock's clock after a suspend: logind's PrepareForSleep(false), watched with gdbus for the lock's whole life, turns the shared Clock at once.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.system

// Clock waits for the next minute on a Timer, which runs on the monotonic
// clock and stops while the machine sleeps: without this the 96 px clock
// would show the time it went to sleep for up to a minute after waking.
// The island hears the wake through isla-system; the lock asks it
// nothing, so it follows logind itself. `gdbus monitor` subscribes to
// logind's signals (no eavesdropping, which the system bus refuses a
// user) and blocks; it prints only when logind signals something, which
// is rare, and this ticks the clock on any PrepareForSleep, start or end.
// It dies with the lock (setpriv's parent death signal): a lock screen
// that crashes and is started again leaves no monitor behind.
Singleton {
    id: root

    // PrepareForSleep signals seen (dev hooks read it).
    property int wakes: 0

    function watch() {
        monitor.running = true;
    }

    Process {
        id: monitor

        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1", "--object-path", "/org/freedesktop/login1"] // i18n: not text
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("PrepareForSleep") < 0) // i18n: not text
                    return;
                root.wakes++;
                Clock.tick();
            }
        }
        // i18n: not text
        onExited: code => console.warn("isla-lock: gdbus monitor ended (" + code + "), the clock turns on its own after a resume")
    }
}
