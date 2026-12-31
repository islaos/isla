pragma Singleton

// The one screen tool that may run: the color picker, text from a region and Annotate never overlap, and none starts while the launcher is on screen.
import QtQuick
import Quickshell
import qs.services.state

// grimblast's cleanup kills every hyprpicker (its freeze layer is one),
// so a pick and a region selection at once would end each other, and
// Annotate's frozen copy would hold the other's freeze layer: start()
// refuses a second tool until finish(). Refused from the open launcher
// (a result, or a key or IPC call while it shows), the launcher still
// closes and the island says "Another screen tool is running"; a key
// refused with no launcher says nothing: the other tool is on screen.
// With the launcher open the launcher closes first and the tool waits
// 320 ms for it to leave the screen, so the frozen frame never holds it;
// reopened inside the wait, it closes again and the wait restarts.
Singleton {
    id: root

    // "color", "text", "annotate", "record" (the recorder's region
    // selection, or its monitor lookup, services/recorder) or "" when
    // none runs.
    property string running: ""
    property var pending: null

    // Runs `fn` for tool `name`; false when another tool runs.
    function start(name, fn) {
        if (running !== "") {
            if (IslaState.launcherOpen) {
                IslaState.closeLauncher();
                ToolNotes.show({
                    kind: "busy",
                    tool: running
                }, qsTrId("tools.toolRun.anotherScreenToolIsRunning"));
            }
            return false;
        }
        running = name;
        if (IslaState.launcherOpen) {
            pending = fn;
            IslaState.closeLauncher();
            wait.restart();
        } else {
            fn();
        }
        return true;
    }

    function finish() {
        running = "";
    }

    Timer {
        id: wait

        interval: 320
        onTriggered: {
            if (IslaState.launcherOpen) {
                IslaState.closeLauncher();
                wait.restart();
                return;
            }
            const fn = root.pending;
            root.pending = null;
            if (fn)
                fn();
        }
    }
}
