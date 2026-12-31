// Pure helpers reading a pick's spec: the listing filter from its globs and MIME types, and the pick's labels.
.pragma library

// A shell glob ("*.png", "IMG_????.[jJ]pg") as a case-insensitive
// regular expression for whole names.
function globRegex(glob) {
    let source = "";
    for (let i = 0; i < glob.length; i++) {
        const c = glob[i];
        const close = c === "[" ? glob.indexOf("]", i + 2) : -1;
        if (c === "*") {
            source += ".*";
        } else if (c === "?") {
            source += ".";
        } else if (close > 0) {
            const set = glob.slice(i + 1, close).replace(/\\/g, "\\\\");
            source += "[" + (set.startsWith("!") ? "^" + set.slice(1) : set) + "]";
            i = close;
        } else {
            source += c.replace(/[.+^${}()|[\]\\]/g, "\\$&");
        }
    }
    return new RegExp("^" + source + "$", "i");
}

// What a pick lists: folders always; files only when picking files and
// they match the chosen filter's globs or MIME types (type/* too).
// Null shows everything.
function filterFor(spec, index, foldersOnly) {
    if (foldersOnly) return (e) => e.dir;
    const filter = index >= 0 && spec ? spec.filters[index] : null;
    if (!filter) return null;
    const globs = (filter.globs || []).map(globRegex);
    const mimes = (filter.mimes || []).map((m) => String(m).toLowerCase());
    if (globs.length === 0 && mimes.length === 0) return null;
    const mimeMatches = (mime) =>
        mimes.some((m) => m === "*/*" || m === mime || (m.endsWith("/*") && mime.startsWith(m.slice(0, -1))));
    return (e) => e.dir || globs.some((r) => r.test(e.name)) || mimeMatches((e.mime || "").toLowerCase());
}

// The pick bar's title: the app's, else the mode's.
function title(spec) {
    if (spec.title) return spec.title;
    const many = spec.multiple;
    if (spec.mode === "save") return qsTrId("files.pickSpec.saveFile");
    if (spec.mode === "saveFiles") return qsTrId("files.pickSpec.saveFiles");
    if (spec.directory) return many ? qsTrId("files.pickSpec.chooseFolders") : qsTrId("files.pickSpec.chooseFolder");
    return many ? qsTrId("files.pickSpec.openFiles") : qsTrId("files.pickSpec.openFile");
}

// The app's label without GTK mnemonics ("_Open"), else the mode's.
function acceptLabel(spec) {
    const label = spec.acceptLabel
        .replace(/__/g, "\u0001")
        .replace(/_/g, "")
        .replace(/\u0001/g, "_");
    if (label !== "") return label;
    if (spec.mode === "save") return qsTrId("files.pickSpec.save");
    if (spec.mode === "saveFiles") return qsTrId("files.pickSpec.saveHere");
    return spec.directory ? qsTrId("files.pickSpec.select") : qsTrId("files.pickSpec.open");
}

// The chosen filter's name, "All files" for none.
function filterName(spec, index) {
    if (!spec || index < 0) return qsTrId("files.pickSpec.allFiles");
    return spec.filters[index].name || qsTrId("files.pickSpec.filter").arg(index + 1);
}
