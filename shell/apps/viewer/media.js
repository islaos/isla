// Isla Viewer's file facts: which files it opens (by type or name), their kind and type label, times as clock text, and the words for each error its native items and its exports report.
.pragma library

.import "media-words.js" as Words
.import "../../services/i18n/locale.js" as Locale

const pictures = {
    png: "image/png",
    jpg: "image/jpeg",
    jpeg: "image/jpeg",
    webp: "image/webp",
    gif: "image/gif",
    avif: "image/avif",
};
const videos = {
    mp4: "video/mp4",
    m4v: "video/mp4",
    webm: "video/webm",
    mkv: "video/x-matroska",
    mov: "video/quicktime",
};
const labels = {
    "image/png": () => qsTrId("viewer.media.pngImage"),
    "image/jpeg": () => qsTrId("viewer.media.jpegImage"),
    "image/webp": () => qsTrId("viewer.media.webpImage"),
    "image/gif": () => qsTrId("viewer.media.gifImage"),
    "image/avif": () => qsTrId("viewer.media.avifImage"),
    "video/mp4": () => qsTrId("viewer.media.mp4Video"),
    "video/webm": () => qsTrId("viewer.media.webmVideo"),
    "video/x-matroska": () => qsTrId("viewer.media.mkvVideo"),
    "video/quicktime": () => qsTrId("viewer.media.movVideo"),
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
    const label = labels[mimeOf(entry)];
    return label ? label() : "";
}

// An entry for a path the folder's listing has not answered yet.
function stub(path) {
    const mime = mimeOfPath(path);
    return {
        path: path,
        name: path.slice(path.lastIndexOf("/") + 1),
        dir: false,
        size: -1,
        mtime: 0,
        kind: mime.startsWith("video/") ? "video" : "image",
        mime: mime,
    };
}

function two(n) {
    return n < 10 ? "0" + n : String(n);
}

// An entry's modification time (seconds) as Info shows it.
function modified(mtime) {
    return Locale.chosen().toString(new Date(mtime * 1000), qsTrId("viewer.media.dMmmYyyyHhMm"));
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
    return Words.errorWords(error, limit, video);
}

// The toast when Copy or Edit (`action` "copy" or "edit") could not
// export the picture (media-words.js).
function exportWords(error, action) {
    return Words.exportWords(error, action);
}
