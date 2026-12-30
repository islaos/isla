pragma Singleton

// Where every window sits, read from Hyprland's request socket (j/clients) as the overview opens and when windows open, close or move, and whether that answer has come.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Quickshell's own refreshToplevels() says nothing when it has its
// answer, and the tiles must not capture before they know their place
// (a window that opened since the last read would jump, and be captured
// twice). So the overview asks the socket itself: one request, one
// answer, then Hyprland closes the connection. The answer is a JSON
// array whose last line is "}]" with no newline after it; the parser
// splits on that, so a reply arrives whole. An empty list ("[]") has no
// such line: a connection that closes with no reply means none.
Singleton {
    id: root

    // Bare hex address (no 0x, no leading zeros) to {at, size, floating,
    // fullscreen}, Hyprland's own fields.
    property var byAddress: ({})
    // The first answer since `clear()` has come.
    property bool ready: false
    property bool busy: false
    property bool again: false
    property bool answered: false

    function bare(address) {
        return String(address).toLowerCase().replace(/^0x/, "").replace(/^0+/, "");
    }

    function of(toplevel) {
        return toplevel ? (byAddress[bare(toplevel.address)] ?? null) : null;
    }

    function fetch() {
        if (busy) {
            again = true;
            return;
        }
        busy = true;
        answered = false;
        socket.connected = true;
        deadline.restart();
    }

    function clear() {
        byAddress = ({});
        ready = false;
        again = false;
    }

    function take(text) {
        answered = true;
        let list = [];
        try {
            list = JSON.parse(text);
        } catch (e) {
            console.warn("isla: overview: unreadable j/clients answer:", e); // i18n: not text
        }
        const next = {};
        for (const c of list)
            next[bare(c.address)] = {
                at: c.at,
                size: c.size,
                floating: c.floating === true,
                fullscreen: Number(c.fullscreen) > 0
            };
        byAddress = next;
        ready = true;
    }

    // The answer came and the connection closed, or none came in time:
    // the tiles then place windows from Quickshell's last read.
    function finished() {
        if (!busy)
            return;
        busy = false;
        deadline.stop();
        socket.connected = false;
        if (!answered)
            take("[]");
        if (again) {
            again = false;
            fetch();
        }
    }

    Socket {
        id: socket

        path: Hyprland.requestSocketPath
        parser: SplitParser {
            splitMarker: "\n}]"
            onRead: data => root.take(data + "\n}]")
        }
        onConnectedChanged: {
            if (connected) {
                write("j/clients");
                flush();
            } else {
                // Hyprland answered and closed: no reconnect.
                root.finished();
            }
        }
    }

    Timer {
        id: deadline

        interval: 1000
        onTriggered: root.finished()
    }
}
