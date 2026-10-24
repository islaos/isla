// Night light's backend: runs hyprsunset only while the screen is warmer than neutral, and eases its temperature in a few hyprctl steps.
import QtQuick
import Quickshell
import Quickshell.Io

// ANALYSIS 3.1: hyprsunset (Hyprland's CTM) is the only gamma path; Isla
// starts it when the screen first warms and stops it once it is back at
// neutral, which hands the screen back to the identity matrix (a crash
// does the same). go(kelvin, ms) eases from the temperature on screen in
// a few discrete steps (8 for a short ease, 10 over a schedule's 30 min),
// never per frame. Each step is one `hyprctl hyprsunset temperature K`,
// one at a time, the last one wins; a step hyprsunset refused (its socket
// not up yet) is sent again shortly. It runs under `setpriv --pdeathsig`,
// so it dies with the island (a restart or a crash) instead of holding
// the compositor's CTM and failing the next island's own. If it quits
// while needed because another one holds this compositor's CTM (its own
// output says "already running", or a hyprsunset of this user in this
// Hyprland instance runs: never one of another session or sandbox), it
// tries once more 500 ms later, since the last island's may still be
// exiting. Past that nothing restarts it until the next go() (a toggle,
// the schedule's next change): `failed` and `reason` say why ("another",
// "missing": no binary, "quit": anything else). ISLA_HYPRSUNSET points the
// sandbox at a build of its own.
Scope {
    id: root

    readonly property int neutral: 6500
    readonly property string bin: Quickshell.env("ISLA_HYPRSUNSET") || "hyprsunset"
    readonly property string instance: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || ""
    // What the screen shows (the last step sent), and where the ease goes.
    property int kelvin: neutral
    property int target: neutral
    // hyprsunset failed to start or quit by itself while needed, and why.
    property bool failed: false
    property string reason: ""

    // Private: the ease in progress.
    property int from: neutral
    property int steps: 0
    property int done: 0
    // Private: the step waiting for the one in flight, retries left.
    property int queued: 0
    property int retries: 0
    // Private: the last exit's code, and the one start retry spent.
    property int exitCode: 0
    property bool restarted: false

    function go(k, ms) {
        target = Math.round(k);
        failed = false;
        reason = "";
        restarted = false;
        if (target === kelvin && !(target < neutral && !proc.running)) {
            ticker.stop();
            settle();
            return;
        }
        if (ms <= 0) {
            ticker.stop();
            apply(target);
            settle();
            return;
        }
        from = kelvin;
        steps = ms > 5000 ? 10 : 8;
        done = 0;
        ticker.interval = Math.max(1, Math.round(ms / steps));
        ticker.restart();
        // Starting cold, hyprsunset comes up neutral and the steps warm it.
        if (!proc.running)
            start(neutral);
    }

    function start(k) {
        proc.command = ["setpriv", "--pdeathsig", "TERM", bin].concat(k >= neutral ? ["-i"] : ["-t", String(k)]);
        proc.running = true;
        kelvin = k;
    }

    // Puts `k` on screen: a fresh hyprsunset starts at it, a running one
    // gets it over IPC.
    function apply(k) {
        if (failed)
            return;
        if (!proc.running) {
            if (k < neutral)
                start(k);
            return;
        }
        kelvin = k;
        send(k);
    }

    function send(k) {
        retries = 6;
        if (sender.running)
            queued = k;
        else
            post(k);
    }

    function post(k) {
        queued = 0;
        sender.command = ["hyprctl", "hyprsunset", "temperature", String(k)];
        sender.running = true;
    }

    // Back at neutral and staying there: hyprsunset goes.
    function settle() {
        if (target >= neutral && kelvin >= neutral && !ticker.running)
            proc.running = false;
    }

    function stepEase() {
        done++;
        const t = done / steps;
        const s = t * t * (3 - 2 * t);
        apply(Math.round(from + (target - from) * s));
        if (done >= steps) {
            ticker.stop();
            settle();
        }
    }

    // An exit while the screen should be warm: the ease stops, and the
    // output and this instance's hyprsunsets tell another one holding the
    // CTM from a missing or crashed one (judged once the output is in).
    function quit(code) {
        kelvin = neutral;
        if (target >= neutral)
            return;
        ticker.stop();
        exitCode = code;
        others.running = true;
    }

    function judge(foreign) {
        const another = foreign || /already running/i.test(output.text + errors.text);
        if (another && !restarted) {
            restarted = true;
            again.restart();
            return;
        }
        failed = true;
        reason = another ? "another" : exitCode === 127 ? "missing" : "quit";
    }

    Process {
        id: proc

        stdout: StdioCollector {
            id: output
        }
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => root.quit(code)
    }

    // This user's hyprsunsets whose environment names this Hyprland
    // instance (Isla's own has exited by now).
    Process {
        id: others

        command: ["sh", "-c", "for p in $(pgrep -u \"$(id -u)\" -x hyprsunset); do tr '\\0' '\\n' <\"/proc/$p/environ\" 2>/dev/null | grep -qxF \"HYPRLAND_INSTANCE_SIGNATURE=$1\" && echo \"$p\"; done; true", "sh", root.instance]
        stdout: StdioCollector {
            onStreamFinished: root.judge(text.trim() !== "")
        }
    }

    Timer {
        id: again

        interval: 500
        onTriggered: if (root.target < root.neutral && !proc.running)
            root.start(root.target)
    }

    Process {
        id: sender

        stdout: StdioCollector {
            onStreamFinished: {
                const ok = text.trim() === "ok";
                if (root.queued > 0)
                    root.post(root.queued);
                else if (!ok && proc.running && root.retries-- > 0)
                    retry.restart();
            }
        }
    }

    Timer {
        id: retry

        interval: 250
        onTriggered: if (!sender.running)
            root.post(root.kelvin)
    }

    Timer {
        id: ticker

        repeat: true
        onTriggered: root.stepEase()
    }
}
