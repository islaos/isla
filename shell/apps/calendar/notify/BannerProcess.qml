// One notify-send banner: runs until the person answers (or it closes) and reports the action's key.
import QtQml
import Quickshell.Io

Process {
    id: proc

    property string eventId

    signal answered(string eventId, string key)

    Component.onCompleted: proc.running = true
    stdout: StdioCollector {
        id: out

        onStreamFinished: {
            const key = out.text.trim();
            if (key !== "")
                proc.answered(proc.eventId, key);
            proc.destroy();
        }
    }
}
