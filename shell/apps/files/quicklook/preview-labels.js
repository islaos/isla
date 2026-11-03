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
// The names rclone gives Google's own documents (exported as office files,
// drawings as SVG) or that an export format may give them.
const GOOGLE_EXPORT = /\.(docx|xlsx|pptx|odt|ods|odp|odg|rtf|epub|svg|pdf|csv|tsv|json|html)$/i;

// A Google Docs, Sheets, Slides or Drawings file in Drive: size 0 (rclone
// cannot tell its size) and an export name. Nothing reads it as a file.
function isGoogleDocument(e) {
    return String(e.path || "").startsWith("drive:") && e.size === 0 && GOOGLE_EXPORT.test(e.name);
}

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
    if (isGoogleDocument(e))
        return "other";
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

// A failed driveUrl, driveFetch or readText on a Drive file in words;
// `label` names the account.
function driveFailure(error, label) {
    return ({
            "drive:signedOut": label + " is signed out",
            "drive:offline": "You are offline",
            "drive:tooBig": "Too big to preview from Drive (over 64 MB)"
        })[error] || String(error);
}
