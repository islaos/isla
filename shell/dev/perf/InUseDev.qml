// Dev IPC for the in-use dots (isladevinuse): add or remove one kind's dot with no app behind it, so frame-rate.sh times a dot sliding into the resting pill.
import QtQuick
import Quickshell.Io
import qs.services.privacy

// add(kind) and remove(kind), kind "mic", "camera" or "screen": the dot
// alone (InUse.forced), no "In use" row. The perf pair is
// isladevinuse.add=camera:isladevinuse.remove=camera (not show and hide:
// `qs ipc call ... show` is read as the CLI's own `show`).
IpcHandler {
    target: "isladevinuse"

    function add(kind: string): string {
        if (!["mic", "camera", "screen"].includes(kind))
            return "unknown kind " + kind;
        if (!InUse.forced.includes(kind))
            InUse.forced = InUse.forced.concat([kind]);
        return "ok";
    }

    function remove(kind: string): string {
        InUse.forced = InUse.forced.filter(k => k !== kind);
        return "ok";
    }
}
