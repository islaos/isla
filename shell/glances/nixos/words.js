// The NixOS glance's words: the title for the switch's state, the card's subtitle and lines, and its phase line ("building 41 of 63").
.pragma library
.import "../../services/nixos/switch-result.js" as Result
.import "when.js" as When

// `s` is the NixSwitch singleton (qs.services.nixos).

function title(s) {
    if (s.running)
        return qsTr("Switching");
    if (!s.shown)
        return "NixOS"; // i18n: not text
    if (s.state === "failed")
        return qsTr("Switch failed");
    return s.status === 4 ? qsTr("Switched, some services failed") : qsTr("Switched");
}

// The state's glyph (`g` is Theme.glyph) and its Theme colour's name.
function glyph(s, g) {
    if (s.running)
        return s.waiting ? g.shieldLock : g.sync;
    if (!s.shown)
        return g.nix;
    return s.state === "failed" || s.status === 4 ? g.alert : g.check;
}

function tone(s) {
    if (s.running)
        return "accent"; // i18n: not text
    if (!s.shown)
        return "ink"; // i18n: not text
    if (s.state === "failed")
        return "danger"; // i18n: not text
    return s.status === 4 ? "warning" : "success"; // i18n: not text
}

// nix's error for the card (cleaned by the helper: no colours, store
// paths as names, no output paths): its first two lines, and for a build
// that failed the last line of its log ("> leaf.c:3: error: ..."), which
// the terminal that ran the switch shows in full.
function brief(error) {
    const head = [];
    let last = "";
    let tail = false;
    for (const line of Result.said(error).split("\n")) {
        if (/^Last \d+ log lines:$/.test(line))
            tail = true;
        else if (tail && line.startsWith("> "))
            last = line.slice(2);
        else if (!tail)
            head.push(line);
    }
    return head.slice(0, 2).concat(last !== "" ? [last] : []).join("\n");
}

// The last result for the card's head and Home's tile: "Switched at
// 14:07"; "" before any.
function last(s) {
    if (s.lastResult === "" || s.endedAt <= 0)
        return "";
    const words = {
        done: qsTr("Switched %1"),
        units: qsTr("Switched with failed services %1"),
        failed: qsTr("Switch failed %1"),
        cancelled: qsTr("Switch cancelled %1"),
        dismissed: qsTr("Cancelled %1, nothing changed")
    };
    return (words[s.lastResult] ?? "").arg(When.when(s.endedAt));
}

// The card's head subtitle.
function sub(s) {
    if (s.running)
        return s.waiting ? qsTr("Waiting for your password") : qsTr("Switching");
    return last(s) || (s.shown ? title(s) : qsTr("No switch from here yet"));
}

// What the card shows: "idle" (Switch), "running" or "result".
function view(s) {
    return s.running ? "running" : s.shown ? "result" : "idle"; // i18n: not text
}

// The finished card's line, when nix gave no error of its own (`units`:
// the services the log names, `logged`: the switch's own first error).
function outcome(s, units, logged) {
    if (s.state === "failed") {
        if (!s.ownRun)
            return qsTr("The switch failed. Its log is in the terminal that ran it.");
        return logged !== "" ? logged : qsTr("The switch failed. Show log has the details.");
    }
    if (s.status !== 4)
        return qsTr("The new generation is active.");
    if (units.length > 0)
        return qsTr("The new generation is active, but these did not start: %1.").arg(units.join(", "));
    return qsTr("The new generation is active. systemctl --failed lists what did not start.");
}

// Why the island's running switch has no Cancel: past its build, it
// waits for the password or activates; "" while it can still cancel.
function locked(s, own) {
    if (!s.running || !own || s.cancellable)
        return "";
    if (s.waiting)
        return qsTr("The build is done. Cancel in the password dialog to stop without changes.");
    if (s.pastBuild)
        return qsTr("Activating cannot be cancelled. The island restarts during it and comes back here.");
    return "";
}

// The phase's verb, lower case for the pill and the card's line.
function verb(s) {
    if (s.waiting)
        return qsTr("waiting for your password");
    switch (s.phase) {
    case "building":
        return qsTr("building");
    case "downloading":
        return qsTr("downloading");
    case "activating":
        return qsTr("activating");
    case "":
        return s.pastBuild ? qsTr("activating") : qsTr("switching");
    default:
        return qsTr("evaluating");
    }
}

// Whether the phase reads with counts ("building 41 of 63").
function counted(s) {
    return (s.phase === "building" || s.phase === "downloading") && s.expected > 0;
}

// The phase line ("building 41 of 63"); "" once it ended.
function line(s) {
    if (!s.running)
        return "";
    return counted(s) ? qsTr("%1 %2 of %3").arg(verb(s)).arg(s.done).arg(s.expected) : verb(s);
}

// The card's progress, 0 to 1, or -1 while it has no counts (the
// indeterminate bar).
function fraction(s) {
    return counted(s) ? Math.min(1, s.done / s.expected) : -1;
}
