// Isla Viewer's file facts: which files it opens (by type or name), their kind and type label, times as clock text, and the words for each error its native items and its exports report.
.pragma library

const pictures = {
    "png": "image/png",
    "jpg": "image/jpeg",
    "jpeg": "image/jpeg",
    "webp": "image/webp",
    "gif": "image/gif",
    "avif": "image/avif"
};
const videos = {
    "mp4": "video/mp4",
    "m4v": "video/mp4",
    "webm": "video/webm",
    "mkv": "video/x-matroska",
    "mov": "video/quicktime"
};
const labels = {
    "image/png": "PNG image",
    "image/jpeg": "JPEG image",
    "image/webp": "WebP image",
    "image/gif": "GIF image",
    "image/avif": "AVIF image",
    "video/mp4": "MP4 video",
    "video/webm": "WebM video",
    "video/x-matroska": "MKV video",
    "video/quicktime": "MOV video"
};

function extension(path) {
    const name = path.slice(path.lastIndexOf("/") + 1);
    const dot = name.lastIndexOf(".");
    return dot > 0 ? name.slice(dot + 1).toLowerCase() : "";
}

// The type Isla Viewer opens `path` as, by its name; "" for none.
function mimeOfPath(path) {
    const ext = extension(path);
    return pictures[ext] || videos[ext] || "";
}

// An Isla Files entry's type, its own when the viewer takes it, else
// by name.
function mimeOf(entry) {
    return labels[entry.mime] !== undefined ? entry.mime : mimeOfPath(entry.path);
}

function shows(entry) {
    return !entry.dir && mimeOf(entry) !== "";
}

function isVideo(entry) {
    return entry !== null && mimeOf(entry).startsWith("video/");
}

function typeLabel(entry) {
    return labels[mimeOf(entry)] || "";
}

// An entry for a path the folder's listing has not answered yet.
function stub(path) {
    const mime = mimeOfPath(path);
    return {
        "path": path,
        "name": path.slice(path.lastIndexOf("/") + 1),
        "dir": false,
        "size": -1,
        "mtime": 0,
        "kind": mime.startsWith("video/") ? "video" : "image",
        "mime": mime
    };
}

function two(n) {
    return n < 10 ? "0" + n : String(n);
}

// "00:27", "01:12", "1:02:03".
function clock(ms) {
    const all = Math.max(0, Math.floor(ms / 1000));
    const h = Math.floor(all / 3600);
    const m = Math.floor(all / 60) % 60;
    const s = all % 60;
    return h > 0 ? h + ":" + two(m) + ":" + two(s) : two(m) + ":" + two(s);
}

// [title, line] for an error of ViewImage or ViewVideo.
function errorWords(error, limit, video) {
    const what = video ? "video" : "picture";
    switch (error) {
    case "missing":
        return ["This file is gone", "It was moved or deleted after the folder was read"];
    case "not-image":
    case "not-video":
        return ["Isla can't open this file", "It is not a picture or a video Isla knows"];
    case "too-large":
        return ["This " + what + " is too large (" + limit + ")", video ? "Isla plays videos up to 7680x4320, 240 fps and 6 hours" : "Isla opens pictures up to 16384 pixels a side and 64 megapixels"];
    case "unsupported":
        return ["Isla can't open this format", "Pictures: PNG, JPEG, WebP, GIF, AVIF. Videos: H.264, HEVC, VP8, VP9, AV1"];
    case "damaged":
        return ["This file is damaged or incomplete", "The player could not read it to the end"];
    case "kernel":
        return ["Isla Viewer needs Landlock", "The system's Landlock is off or older than Linux 6.2"];
    case "unavailable":
        return ["Isla Viewer's player isn't installed", "Its player or bubblewrap is missing from the system"];
    case "gpu":
        return ["This " + what + " can't be shown", "The graphics card did not take its frames"];
    case "crashed":
        return ["This " + what + " can't be shown", "The player stopped while reading it"];
    case "timeout":
        return ["This " + what + " can't be shown", "The player took too long to answer"];
    default:
        return ["This " + what + " can't be shown", error];
    }
}

// The toast when Copy or Edit (`action` "copy" or "edit") could not
// export the picture: ViewerExport's errors, the picture's own among them
// (the player refused it: the same reason the well gives).
function exportWords(error, action) {
    if (error === "too-large")
        return "This picture is too large to " + action + " (over 64 megapixels or 16384 pixels a side)";
    const not = "This picture can't be " + (action === "copy" ? "copied" : "edited");
    switch (error) {
    case "not-ready":
        return not + " until it shows";
    case "no-runtime":
        return not + ": Isla has no runtime folder (XDG_RUNTIME_DIR)";
    case "missing":
        return not + ": the file is gone";
    case "not-image":
        return not + ": it is not a picture Isla knows";
    case "unsupported":
        return not + ": Isla can't open this format";
    case "kernel":
        return not + ": Isla Viewer needs Landlock";
    case "damaged":
        return not + ": the file is damaged or incomplete";
    case "crashed":
        return not + ": the player stopped while reading it";
    case "timeout":
        return not + ": the player took too long to answer";
    case "unavailable":
        return not + ": the player isn't installed";
    case "write":
        return not + ": Isla could not write its copy";
    default:
        return not;
    }
}
