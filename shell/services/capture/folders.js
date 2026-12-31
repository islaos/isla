// Where Capture saves: the folder choices for screenshots and recordings (state.json's captureFolder and recordFolder), their paths and labels.
.pragma library

// Per kind, the keys in menu order with their base (an XDG user dir, from
// its variable or the home's own name) and the folder under it; the first
// is the default.
const choices = {
    shot: [
        ["screenshots", "PICTURES", "Pictures", "Screenshots"], // i18n: not text
        ["pictures", "PICTURES", "Pictures", ""], // i18n: not text
        ["desktop", "DESKTOP", "Desktop", ""], // i18n: not text
        ["downloads", "DOWNLOAD", "Downloads", ""], // i18n: not text
    ],
    record: [
        ["isla", "VIDEOS", "Videos", "Isla"], // i18n: not text
        ["videos", "VIDEOS", "Videos", ""], // i18n: not text
        ["desktop", "DESKTOP", "Desktop", ""], // i18n: not text
        ["downloads", "DOWNLOAD", "Downloads", ""], // i18n: not text
    ],
};

function choice(kind, key) {
    const list = choices[kind];
    return list.find((c) => c[0] === key) || list[0];
}

function keys(kind) {
    return choices[kind].map((c) => c[0]);
}

// "Pictures/Screenshots", "Desktop".
function label(kind, key) {
    const c = choice(kind, key);
    return c[3] ? c[2] + "/" + c[3] : c[2];
}

// `env(name)` reads the environment; the folder's absolute path.
function path(kind, key, env) {
    const c = choice(kind, key);
    const base = env("XDG_" + c[1] + "_DIR") || env("HOME") + "/" + c[2]; // i18n: not text
    return c[3] ? base + "/" + c[3] : base;
}
