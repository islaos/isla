// The NixOS glance's words: the title for the switch's state and its phase line ("building 41 of 63").
.pragma library

// `s` is the NixSwitch singleton (qs.services.nixos).

function title(s) {
    if (s.running)
        return "Switching";
    if (s.state === "failed")
        return "Switch failed";
    return s.status === 4 ? "Switched, some services failed" : "Switched";
}

// The state's glyph (`g` is Theme.glyph) and its Theme colour's name.
function glyph(s, g) {
    return s.running ? g.sync : s.state === "failed" || s.status === 4 ? g.alert : g.check;
}

function tone(s) {
    if (s.running)
        return "accent";
    if (s.state === "failed")
        return "danger";
    return s.status === 4 ? "warning" : "success";
}

// nix's error for the card (cleaned by the helper: no colours, store
// paths as names, no output paths): its first two lines, and for a build
// that failed the last line of its log ("> leaf.c:3: error: ..."), which
// the terminal that ran the switch shows in full.
function brief(error) {
    const head = [];
    let last = "";
    let tail = false;
    for (const line of error.split("\n")) {
        if (/^Last \d+ log lines:$/.test(line))
            tail = true;
        else if (tail && line.startsWith("> "))
            last = line.slice(2);
        else if (!tail)
            head.push(line);
    }
    return head.slice(0, 2).concat(last !== "" ? [last] : []).join("\n");
}

// The phase's verb, lower case for the pill and the card's line.
function verb(s) {
    switch (s.phase) {
    case "building":
        return "building";
    case "downloading":
        return "downloading";
    case "activating":
        return "activating";
    default:
        return "evaluating";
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
    return counted(s) ? verb(s) + " " + s.done + " of " + s.expected : verb(s);
}

// The card's progress, 0 to 1, or -1 while it has no counts (the
// indeterminate bar).
function fraction(s) {
    return counted(s) ? Math.min(1, s.done / s.expected) : -1;
}
