// Quick Look's pure helpers: which body previews an entry, its kind label, meta line and durations.
.pragma library

// Kind -> [suffix after the extension, label without one]. A null suffix
// means the label never shows the extension.
const KIND_LABELS = {
    "image": [" image", "Image"],
    "video": [" video", "Video"],
    "audio": [" audio", "Audio"],
    "pdf": [null, "PDF"],
    "text": [" text", "Text"],
    "code": [" source", "Source code"],
    "archive": [" archive", "Archive"],
    "document": [null, "Document"],
    "spreadsheet": [null, "Spreadsheet"],
    "presentation": [null, "Presentation"],
    "font": [null, "Font"],
    "executable": [null, "Program"]
};
const OTHER_LABEL = [" file", "File"];

function isText(e) {
    const mime = e.mime || "";
    return e.kind === "text" || e.kind === "code" || mime.startsWith("text/") || /json|xml|yaml|toml|javascript|x-sh|x-shellscript/.test(mime);
}

// The body that previews `e`: folder, image, pdf, media, text or other.
function viewKind(e) {
    if (!e)
        return "";
    if (e.dir)
        return "folder";
    if (e.kind === "image")
        return "image";
    if (e.kind === "pdf")
        return "pdf";
    if (e.kind === "video" || e.kind === "audio")
        return "media";
    return isText(e) ? "text" : "other";
}

function kindLabel(e) {
    if (!e)
        return "";
    if (e.dir)
        return "Folder";
    const dot = e.name.lastIndexOf(".");
    const ext = dot > 0 ? e.name.slice(dot + 1).toUpperCase() : "";
    const label = Object.prototype.hasOwnProperty.call(KIND_LABELS, e.kind) ? KIND_LABELS[e.kind] : OTHER_LABEL;
    return label[0] !== null && ext ? ext + label[0] : label[1];
}

function itemCount(items) {
    return items === 1 ? "1 item" : (items >= 0 ? items + " items" : "");
}

// The header's meta line; `size` and `date` come formatted by the caller.
function meta(e, detail, size, date) {
    const parts = [kindLabel(e)];
    if (detail !== "")
        parts.push(detail);
    parts.push(e.dir ? itemCount(e.items) : size);
    parts.push(date);
    return parts.filter(p => p !== "").join(", ");
}

function duration(ms) {
    const s = Math.round(ms / 1000);
    const h = Math.floor(s / 3600);
    const m = Math.floor(s / 60) % 60;
    const pad = v => String(v).padStart(2, "0");
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
}

// A readText answer with no text: empty while loading, or carrying an error.
function textAnswer(path, error) {
    return {
        "path": path,
        "text": "",
        "truncated": false,
        "binary": false,
        "error": error
    };
}
