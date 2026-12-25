pragma Singleton

// The NixOS switch the island starts: the user's switch command (modules.isla.nixos.switchCommand) run by switch.sh outside the island, found again when the island starts, cancelled on request, and how it ended.
import QtQuick
import Quickshell
import "switch-result.js" as Result
import Quickshell.Io
import qs.services.core

// switch.sh runs the command in the transient user unit isla-switch (or
// its own session inside a sandbox), so the switch survives the island
// it restarts: attach() asks once at start. While one runs, `waiter`
// blocks on switch.sh's lock (no CPU, no polling) and reports how it
// ended; nothing else runs here. Without ISLA_SWITCH_COMMAND there is no
// command, no attach and no button.
Singleton {
    id: root

    readonly property string command: (Quickshell.env("ISLA_SWITCH_COMMAND") ?? "").trim() // i18n: not text
    readonly property bool available: command !== ""
    readonly property string script: Qt.resolvedUrl("switch.sh").toString().replace(/^file:\/\//, "")
    // "idle", "starting", "running" or "stopping".
    property string phase: "idle"
    readonly property bool active: phase !== "idle"
    // The run's own pid (switch.sh's), the root of everything the switch
    // starts: polkit's requests from it name it in their ancestry.
    property int pid: 0
    // How the last run ended: {code, cancelled, started, ended (ms)}, or
    // null.
    property var last: null

    // A run started, or found running (`resumed`: the island restarted
    // under it).
    signal begun(bool resumed)
    // A run ended: {code, cancelled, ended, error}; `error` only when it
    // never started.
    signal ended(var result)
    // An end the island already showed, found again at start: {code,
    // cancelled, ended}.
    signal recalled(var result)

    function attach() {
        if (!available)
            return;
        cmd.run("bash \"$1\" status", [script], (code, out) => { // i18n: not text
            const s = parse(out);
            if (!s || phase !== "idle")
                return;
            if (s.state === "running") {
                follow(s, true);
                return;
            }
            last = s;
            // An end the island never showed: the switch restarted it
            // and ended while it was down.
            if (!s.seen && Date.now() - s.ended < 600000)
                close(s);
            else if (s.state === "ended")
                recalled({
                    code: s.code,
                    cancelled: s.cancelled === true,
                    ended: s.ended
                });
        });
    }

    // False while one runs or starts, or without a command.
    function start() {
        if (!available || phase !== "idle")
            return false;
        phase = "starting";
        cmd.run("bash \"$1\" start \"$2\"", [script, command], (code, out) => { // i18n: not text
            const s = parse(out);
            if (code === 0 && s && s.state === "running") {
                follow(s, false);
            } else if (code === 12) {
                phase = "idle";
                attach();
            } else {
                phase = "idle";
                ended({
                    code: -1,
                    cancelled: false,
                    ended: Date.now(),
                    error: Result.NOT_STARTED
                });
            }
        });
        return true;
    }

    function cancel() {
        if (phase !== "running")
            return;
        phase = "stopping";
        cmd.run("bash \"$1\" stop >/dev/null", [script], () => {}); // i18n: not text
    }

    function follow(s, resumed) {
        pid = s.pid;
        phase = "running";
        waiter.running = true;
        begun(resumed);
    }

    // The end goes out first, so the switch's state is final before the
    // run reads as idle (the log stays loaded for a failure throughout).
    function finish(text) {
        const s = parse(text);
        close(s && s.state === "ended" ? s : {
            code: 1,
            cancelled: false,
            ended: Date.now()
        });
        phase = "idle";
        pid = 0;
    }

    function close(s) {
        last = s;
        ended({
            code: s.code,
            cancelled: s.cancelled === true,
            ended: s.ended,
            error: ""
        });
        cmd.run("bash \"$1\" seen", [script], () => {}); // i18n: not text
    }

    function parse(text) {
        try {
            return text.trim() === "" ? null : JSON.parse(text);
        } catch (e) {
            return null;
        }
    }

    Component.onCompleted: attach()

    CommandQueue {
        id: cmd
    }

    // Blocks until the run ends (switch.sh holds a lock while it runs),
    // then prints how it ended.
    Process {
        id: waiter

        command: ["bash", root.script, "wait"]
        stdout: StdioCollector {
            onStreamFinished: root.finish(text)
        }
    }
}
