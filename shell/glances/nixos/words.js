// The NixOS glance's words: the title for the switch's state, the card's subtitle and lines, and its phase line ("building 41 of 63").
.pragma library
.import "../../services/nixos/switch-result.js" as Result
.import "when.js" as When

// `s` is the NixSwitch singleton (qs.services.nixos).

function title(s) {
    if (s.running) return qsTrId("glances.words.switching");
    if (!s.shown) return "NixOS"; // i18n: not text
    if (s.state === "failed") return qsTrId("glances.words.switchFailed");
    return s.status === 4 ? qsTrId("glances.words.switchedSomeServicesFailed") : qsTrId("glances.words.switched");
}

// The state's glyph (`g` is Theme.glyph) and its Theme colour's name.
function glyph(s, g) {
    if (s.running) return s.waiting ? g.shieldLock : g.sync;
    if (!s.shown) return g.nix;
    return s.state === "failed" || s.status === 4 ? g.alert : g.check;
}

function tone(s) {
    if (s.running) return "accent"; // i18n: not text
    if (!s.shown) return "ink"; // i18n: not text
    if (s.state === "failed") return "danger"; // i18n: not text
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
        if (/^Last \d+ log lines:$/.test(line)) tail = true;
        else if (tail && line.startsWith("> ")) last = line.slice(2);
        else if (!tail) head.push(line);
    }
    return head
        .slice(0, 2)
        .concat(last !== "" ? [last] : [])
        .join("\n");
}

// The last result for the card's head and Home's tile: "Switched at
// 14:07"; "" before any.
function last(s) {
    if (s.lastResult === "" || s.endedAt <= 0) return "";
    const words = {
        done: qsTrId("glances.words.switched2"),
        units: qsTrId("glances.words.switchedWithFailedServices"),
        failed: qsTrId("glances.words.switchFailed2"),
        cancelled: qsTrId("glances.words.switchCancelled"),
        dismissed: qsTrId("glances.words.cancelledNothingChanged"),
    };
    return (words[s.lastResult] ?? "").arg(When.when(s.endedAt));
}

// The card's head subtitle.
function sub(s) {
    if (s.running)
        return s.waiting ? qsTrId("glances.words.waitingForYourPassword") : qsTrId("glances.words.switching");
    return last(s) || (s.shown ? title(s) : qsTrId("glances.words.noSwitchFromHereYet"));
}

// What the card shows: "idle" (Switch), "running" or "result".
function view(s) {
    return s.running ? "running" : s.shown ? "result" : "idle"; // i18n: not text
}

// The finished card's line, when nix gave no error of its own (`units`:
// the services the log names, `logged`: the switch's own first error).
function outcome(s, units, logged) {
    if (s.state === "failed") {
        if (!s.ownRun) return qsTrId("glances.words.theSwitchFailedItsLog");
        return logged !== "" ? logged : qsTrId("glances.words.theSwitchFailedShowLog");
    }
    if (s.status !== 4) return qsTrId("glances.words.theNewGenerationIsActive");
    if (units.length > 0) return qsTrId("glances.words.theNewGenerationIsActiveBut").arg(units.join(", "));
    return qsTrId("glances.words.theNewGenerationIsActiveSystemctl");
}

// Why the island's running switch has no Cancel: past its build, it
// waits for the password or activates; "" while it can still cancel.
function locked(s, own) {
    if (!s.running || !own || s.cancellable) return "";
    if (s.waiting) return qsTrId("glances.words.theBuildIsDoneCancel");
    if (s.pastBuild) return qsTrId("glances.words.activatingCannotBeCancelledThe");
    return "";
}

// The phase's verb, lower case for the pill and the card's line.
function verb(s) {
    if (s.waiting) return qsTrId("glances.words.waitingForYourPassword2");
    switch (s.phase) {
        case "building":
            return qsTrId("glances.words.building");
        case "downloading":
            return qsTrId("glances.words.downloading");
        case "activating":
            return qsTrId("glances.words.activating");
        case "":
            return s.pastBuild ? qsTrId("glances.words.activating") : qsTrId("glances.words.switching2");
        default:
            return qsTrId("glances.words.evaluating");
    }
}

// Whether the phase reads with counts ("building 41 of 63").
function counted(s) {
    return (s.phase === "building" || s.phase === "downloading") && s.expected > 0;
}

// The phase line ("building 41 of 63"); "" once it ended.
function line(s) {
    if (!s.running) return "";
    return counted(s) ? qsTrId("glances.words.of").arg(verb(s)).arg(s.done).arg(s.expected) : verb(s);
}

// The card's progress, 0 to 1, or -1 while it has no counts (the
// indeterminate bar).
function fraction(s) {
    return counted(s) ? Math.min(1, s.done / s.expected) : -1;
}
