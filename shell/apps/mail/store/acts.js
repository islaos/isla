// Mail's triage ops as data: each op's inverse, whether it takes a row out of the listed box, its flag change, and its toast words (texts.js).
.pragma library
.import "texts.js" as Words

const INVERSE = {
    archive: "unarchive",
    unarchive: "archive",
    trash: "untrash",
    untrash: "trash",
    spam: "notSpam",
    notSpam: "spam",
    read: "unread",
    unread: "read",
    star: "unstar",
    unstar: "star",
    important: "notImportant",
    notImportant: "important",
    label: "unlabel", // i18n: not text
    unlabel: "label",
};

// What each op sets on a thread and its messages.
const FLAGS = {
    read: { unread: false },
    unread: { unread: true },
    star: { starred: true },
    unstar: { starred: false },
    important: { important: true },
    notImportant: { important: false },
};

function known(op) {
    return INVERSE[op] !== undefined;
}

function inverse(op) {
    return INVERSE[op] || "";
}

// Whether `op` takes a thread out of the list of box `box` (a role id or
// "label:<name>"), as Gmail's own views would.
function removes(op, box, label) {
    switch (op) {
        case "archive":
            return box === "inbox";
        case "trash":
            return box !== "trash";
        case "spam":
            return box !== "spam";
        case "untrash":
            return box === "trash";
        case "notSpam":
            return box === "spam";
        case "unstar":
            return box === "starred";
        case "notImportant":
            return box === "important";
        case "unlabel":
            return box === "label:" + label;
        default:
            return false;
    }
}

// A copy of thread row `t` with `op` applied to its flags and labels.
function applyRow(t, op, label) {
    const next = Object.assign({}, t, FLAGS[op] || {});
    if (op === "label" && !t.labels.includes(label)) next.labels = t.labels.concat([label]);
    else if (op === "unlabel") next.labels = t.labels.filter((l) => l !== label);
    return next;
}

// A copy of the reader's {thread, messages} with `op` applied: only the
// flags of each message change (new objects, same bodies), and the
// messages array stays the same object for an op that sets none.
function applyOpen(open, op, label) {
    const flags = FLAGS[op];
    const touches = flags && op !== "important" && op !== "notImportant";
    return {
        thread: applyRow(open.thread, op, label),
        messages: touches ? open.messages.map((m) => Object.assign({}, m, flags)) : open.messages,
    };
}

function done(op, count) {
    return Words.done(op, count);
}

function failed(op) {
    return Words.failed(op);
}
