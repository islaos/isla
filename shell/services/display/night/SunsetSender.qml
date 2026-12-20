// Sends hyprsunset's temperature steps over hyprctl, one at a time with the newest waiting, and sends a step again shortly when hyprsunset refused it (its socket not up yet).
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // hyprsunset is running, and the temperature the screen shows.
    property bool alive: false
    property int current: 0
    // The step waiting for the one in flight, and the retries left.
    property int queued: 0
    property int retries: 0

    function send(k) {
        retries = 6;
        if (proc.running)
            queued = k;
        else
            post(k);
    }

    function post(k) {
        queued = 0;
        proc.command = ["hyprctl", "hyprsunset", "temperature", String(k)];
        proc.running = true;
    }

    Process {
        id: proc

        stdout: StdioCollector {
            onStreamFinished: {
                const ok = text.trim() === "ok";
                if (root.queued > 0)
                    root.post(root.queued);
                else if (!ok && root.alive && root.retries-- > 0)
                    retry.restart();
            }
        }
    }

    Timer {
        id: retry

        interval: 250
        onTriggered: if (!proc.running)
            root.post(root.current)
    }
}
