// Pure helpers for the picker tray: accepted types, type matching and labels, place chips, the shelf's order.
.pragma library

// The request's accepted types, lower case, without the catch-alls.
function acceptedTypes(request) {
    return request.acceptedMimeTypes
        ? Array.from(request.acceptedMimeTypes)
              .map((t) => String(t).trim().toLowerCase())
              .filter((t) => t !== "" && t !== "*" && t !== "*/*")
        : [];
}

// Does `entry` match one of the page's accepted types (MIME globs like
// image/*, exact MIME types, .ext suffixes)?
function matches(types, entry) {
    if (types.length === 0) return true;
    const mime = (entry.mime || "").toLowerCase();
    const name = entry.name.toLowerCase();
    for (const type of types) {
        if (type.startsWith(".")) {
            if (name.endsWith(type)) return true;
        } else if (type.endsWith("/*")) {
            if (mime.startsWith(type.slice(0, -1))) return true;
        } else if (mime === type) {
            return true;
        }
    }
    return false;
}

// The accepted types as one of the filter's groups.
function typesGroup(types) {
    const set = new Set(types);
    if (types.length === 0) return "all"; // i18n: not text
    if (set.size === 2 && set.has("image/*") && set.has("video/*")) return "media"; // i18n: not text
    const single = { "image/*": "photos", "video/*": "videos", "audio/*": "audio" };
    return (set.size === 1 && single[types[0]]) || "supported"; // i18n: not text
}

// What the filter chip calls the accepted types.
function typesLabel(types) {
    const labels = {
        all: qsTr("All files"),
        media: qsTr("Photos and videos"),
        photos: qsTr("Photos"),
        videos: qsTr("Videos"),
        audio: qsTr("Audio"),
        supported: qsTr("Supported files"),
    };
    return labels[typesGroup(types)];
}

// The empty listing's line while the filter hides every file.
function noneLabel(types) {
    const lines = {
        all: "",
        media: qsTr("No photos and videos here. F shows every file."),
        photos: qsTr("No photos here. F shows every file."),
        videos: qsTr("No videos here. F shows every file."),
        audio: qsTr("No audio here. F shows every file."),
        supported: qsTr("No supported files here. F shows every file."),
    };
    return lines[typesGroup(types)];
}

// The place chips: the shelf when it holds something the page takes,
// recent files, the usual folders found among `places`, the bookmarks,
// then Home.
function chips(shelfMatches, places) {
    const list = [];
    if (shelfMatches)
        list.push({
            key: "shelf",
            label: qsTr("Shelf"),
        });
    list.push({
        key: "recent:",
        label: qsTr("Recent"),
    });
    const usual = ["pictures", "screenshots", "videos", "downloads", "documents"].map((icon) =>
        places.find((p) => p.icon === icon && p.path !== "")
    );
    const home = places.find((p) => p.kind === "home" && p.path !== "");
    for (const found of usual.concat(
        places.filter((p) => p.kind === "bookmark"),
        [home]
    )) {
        if (found)
            list.push({
                key: found.path,
                label: found.kind === "home" ? qsTr("Home") : found.name,
                bookmark: found.kind === "bookmark",
            });
    }
    return list;
}

// The shelf as collected, files before folders. Folders and recent files
// come from the core already ordered (`newest`).
function filesFirst(list) {
    return list.filter((e) => !e.dir).concat(list.filter((e) => e.dir));
}

// The 1-based pick number of `path`, or 0 when it is not picked.
function orderOf(selected, path) {
    for (let i = 0; i < selected.length; i++) if (selected[i].path === path) return i + 1;
    return 0;
}
