pragma Singleton

// Focus's Unlock: a 60 second wait with a new line every 6 s, cancelled at any time, that pauses the block for 15 minutes when it runs out.
import QtQuick
import Quickshell
import "messages.js" as Messages

// One wait for every island; the card that started it shows it and
// cancels it when it closes. The lines start at a random one, so the
// same few never always open the wait.
Singleton {
    id: root

    readonly property int seconds: 60
    readonly property int perLine: 6

    property bool running: false
    property int left: seconds
    property int first: 0
    readonly property string line: Messages.at(first + Math.floor((seconds - left) / perLine))
    // 0 at the start, 1 when the pause begins.
    readonly property real progress: (seconds - left) / seconds

    function start() {
        if (running || !Focus.active)
            return;
        first = Math.floor(Math.random() * Messages.count());
        left = seconds;
        running = true;
    }

    function cancel() {
        running = false;
        left = seconds;
    }

    // The block lifted meanwhile (the window ended, a pause from the CLI).
    Connections {
        target: Focus

        function onActiveChanged() {
            if (!Focus.active)
                root.cancel();
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            root.left -= 1;
            if (root.left > 0)
                return;
            root.running = false;
            Focus.pause();
            root.left = root.seconds;
        }
    }
}
