// Pure helpers for the picker tray: accepted types, type matching and labels, place chips, ordering.
.pragma library

// The request's accepted types, lower case, without the catch-alls.
function acceptedTypes(request) {
    return request.acceptedMimeTypes ? Array.from(request.acceptedMimeTypes).map(t => String(t).trim().toLowerCase()).filter(t => t !== "" && t !== "*" && t !== "*/*") : [];
}

// Does `entry` match one of the page's accepted types (MIME globs like
// image/*, exact MIME types, .ext suffixes)?
function matches(types, entry) {
    if (types.length === 0)
        return true;
    const mime = (entry.mime || "").toLowerCase();
    const name = entry.name.toLowerCase();
    for (const type of types) {
        if (type.startsWith(".")) {
            if (name.endsWith(type))
                return true;
        } else if (type.endsWith("/*")) {
            if (mime.startsWith(type.slice(0, -1)))
                return true;
        } else if (mime === type) {
            return true;
        }
    }
    return false;
}

// What the filter chip calls the accepted types.
function typesLabel(types) {
    const set = new Set(types);
    const images = set.has("image/*");
    const videos = set.has("video/*");
    if (types.length === 0)
        return "All files";
    if (images && videos && set.size === 2)
        return "Photos and videos";
    if (images && set.size === 1)
        return "Photos";
    if (videos && set.size === 1)
        return "Videos";
    if (set.has("audio/*") && set.size === 1)
        return "Audio";
    return "Supported files";
}

// The place chips: the shelf when it holds something the page takes,
// recent files, the usual folders found among `places`, the bookmarks,
// then Home.
function chips(shelfMatches, places) {
    const list = [];
    if (shelfMatches)
        list.push({
            "key": "shelf",
            "label": "Shelf"
        });
    list.push({
        "key": "recent:",
        "label": "Recent"
    });
    const usual = ["pictures", "screenshots", "videos", "downloads", "documents"].map(icon => places.find(p => p.icon === icon && p.path !== ""));
    const home = places.find(p => p.kind === "home" && p.path !== "");
    for (const found of usual.concat(places.filter(p => p.kind === "bookmark"), [home])) {
        if (found)
            list.push({
                "key": found.path,
                "label": found.kind === "home" ? "Home" : found.name,
                "bookmark": found.kind === "bookmark"
            });
    }
    return list;
}

// Files newest first (recents by last use, the shelf as collected),
// folders after them.
function arrange(list, folder) {
    const files = list.filter(e => !e.dir);
    const dirs = list.filter(e => e.dir);
    if (folder !== "shelf") {
        const key = e => e.used || e.mtime || 0;
        files.sort((a, b) => key(b) - key(a));
        dirs.sort((a, b) => key(b) - key(a));
    }
    return files.concat(dirs);
}

// The 1-based pick number of `path`, or 0 when it is not picked.
function orderOf(selected, path) {
    for (let i = 0; i < selected.length; i++)
        if (selected[i].path === path)
            return i + 1;
    return 0;
}
