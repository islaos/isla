// Quick Look's pure helpers: which body previews an entry, its kind label, meta line and durations.
.pragma library
.import "../../../services/i18n/fill.js" as Fill

// Kind -> [suffix after the extension, label without one]. A null suffix
// means the label never shows the extension.
const KIND_LABELS = {
    image: [QT_TR_NOOP("%1 image"), QT_TR_NOOP("Image")],
    video: [QT_TR_NOOP("%1 video"), QT_TR_NOOP("Video")],
    audio: [QT_TR_NOOP("%1 audio"), QT_TR_NOOP("Audio")],
    pdf: [null, QT_TR_NOOP("PDF")],
    text: [QT_TR_NOOP("%1 text"), QT_TR_NOOP("Text")],
    code: [QT_TR_NOOP("%1 source"), QT_TR_NOOP("Source code")],
    archive: [QT_TR_NOOP("%1 archive"), QT_TR_NOOP("Archive")],
    document: [null, QT_TR_NOOP("Document")],
    spreadsheet: [null, QT_TR_NOOP("Spreadsheet")],
    presentation: [null, QT_TR_NOOP("Presentation")],
    font: [null, QT_TR_NOOP("Font")],
    executable: [null, QT_TR_NOOP("Program")],
};
const OTHER_LABEL = [QT_TR_NOOP("%1 file"), QT_TR_NOOP("File")];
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
    return (
        e.kind === "text" ||
        e.kind === "code" ||
        mime.startsWith("text/") ||
        /json|xml|yaml|toml|javascript|x-sh|x-shellscript/.test(mime)
    );
}

// The body that previews `e`: folder, image, pdf, media, text or other.
function viewKind(e) {
    if (!e) return "";
    if (e.dir) return "folder"; // i18n: not text
    if (isGoogleDocument(e)) return "other"; // i18n: not text
    if (e.kind === "image") return "image"; // i18n: not text
    if (e.kind === "pdf") return "pdf"; // i18n: not text
    if (e.kind === "video" || e.kind === "audio") return "media"; // i18n: not text
    return isText(e) ? "text" : "other"; // i18n: not text
}

function kindLabel(e) {
    if (!e) return "";
    if (e.dir) return qsTr("Folder");
    const dot = e.name.lastIndexOf(".");
    const ext = dot > 0 ? e.name.slice(dot + 1).toUpperCase() : "";
    const label = Object.prototype.hasOwnProperty.call(KIND_LABELS, e.kind) ? KIND_LABELS[e.kind] : OTHER_LABEL;
    return label[0] !== null && ext ? Fill.fill(qsTr(label[0]), [ext]) : qsTr(label[1]);
}

// The word for an entry's kind id, as the search preview and Properties show it.
function kindName(kind) {
    const names = {
        image: qsTr("Image"),
        video: qsTr("Video"),
        audio: qsTr("Audio"),
        pdf: qsTr("Pdf"),
        text: qsTr("Text"),
        code: qsTr("Code"),
        archive: qsTr("Archive"),
        document: qsTr("Document"),
        spreadsheet: qsTr("Spreadsheet"),
        presentation: qsTr("Presentation"),
        font: qsTr("Font"),
        executable: qsTr("Executable"),
        other: qsTr("Other"),
    };
    return names[kind] || kind.charAt(0).toUpperCase() + kind.slice(1);
}

function itemCount(items) {
    return items >= 0 ? qsTr("%n item(s)", "", items) : "";
}

// The header's meta line; `size` and `date` come formatted by the caller.
function meta(e, detail, size, date) {
    const parts = [kindLabel(e)];
    if (detail !== "") parts.push(typeof detail === "number" ? qsTr("%n page(s)", "", detail) : detail);
    parts.push(e.dir ? itemCount(e.items) : size);
    parts.push(date);
    return parts.filter((p) => p !== "").join(", ");
}

function duration(ms) {
    const s = Math.round(ms / 1000);
    const h = Math.floor(s / 3600);
    const m = Math.floor(s / 60) % 60;
    const pad = (v) => String(v).padStart(2, "0");
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
}

// A readText answer with no text: empty while loading, or carrying an error.
function textAnswer(path, error) {
    return {
        path: path,
        text: "",
        truncated: false,
        binary: false,
        error: error,
    };
}

// A failed driveUrl, driveFetch or readText on a Drive file in words;
// `label` names the account.
function driveFailure(error, label) {
    return (
        {
            "drive:signedOut": qsTr("%1 is signed out").arg(label),
            "drive:offline": qsTr("You are offline"),
            "drive:tooBig": qsTr("Too big to preview from Drive (over 64 MB)"),
        }[error] || String(error)
    );
}
