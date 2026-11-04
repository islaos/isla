// Packed backups' restic mounts (<root>/<remote>/tags/isla-<id>/<version><source>): the account, crumbs, the way up, names.
.pragma library

// A path under the mounts' `root`: {remote, mount, rest} (the folders below
// the mount), or null.
function parse(path, root) {
    if (!root || typeof path !== "string" || !path.startsWith(root + "/"))
        return null;
    const parts = path.slice(root.length + 1).split("/").filter(p => p !== "");
    if (parts.length === 0)
        return null;
    return {
        "remote": parts[0],
        "mount": root + "/" + parts[0],
        "rest": parts.slice(1)
    };
}

// "k3f9" for the tag "isla-k3f9", else "".
function idOfTag(name) {
    return String(name || "").startsWith("isla-") ? name.slice(5) : "";
}

function baseName(path) {
    return path.slice(path.lastIndexOf("/") + 1);
}

// "Latest", or a version folder's time ("2026-11-03T14:05:22+01:00") as
// "Nov 3 2026, 14:05"; a name that is no time stays as it is.
function versionName(name) {
    if (name === "latest")
        return "Latest";
    const date = new Date(name);
    return isNaN(date.getTime()) ? name : Qt.formatDateTime(date, "MMM d yyyy, hh:mm");
}

// The version folder `path` is in, with the source's absolute folders
// skipped when it is there: {top, start} or null. `sourceOf(tag)` is the
// source of the backup with that tag, or "".
function version(path, p, sourceOf) {
    if (p.rest[0] !== "tags" || p.rest.length < 3)
        return null;
    const top = p.mount + "/tags/" + p.rest[1] + "/" + p.rest[2];
    const source = sourceOf(p.rest[1]);
    const skips = source !== "" && (path === top + source || path.startsWith(top + source + "/"));
    return {
        "top": top,
        "start": skips ? top + source : top
    };
}

// Where entering `path` goes: the mount itself opens at its tags, and a
// version folder at the backed up folder inside it.
function entered(path, root, sourceOf) {
    const p = parse(path, root);
    if (!p)
        return path;
    if (p.rest.length === 0)
        return p.mount + "/tags";
    const source = p.rest.length === 3 && p.rest[0] === "tags" ? sourceOf(p.rest[1]) : "";
    return source ? p.mount + "/" + p.rest.join("/") + source : path;
}

// The folder above `path`: past the source's folders to the versions, and
// from the tags to the Drive folder that holds the repository.
function parentOf(path, root, sourceOf) {
    const p = parse(path, root);
    if (!p)
        return "";
    if (p.rest.length <= 1)
        return "drive:" + p.remote + "/Backup";
    const at = version(path, p, sourceOf);
    if (at && path === at.start)
        return p.mount + "/tags/" + p.rest[1];
    return path.slice(0, path.lastIndexOf("/"));
}

// The account (with `glyph`), "Packed", the backup's folder name, the
// version, then each folder below the backed up one.
function crumbs(path, root, label, glyph, sourceOf) {
    const p = parse(path, root);
    if (!p)
        return [];
    const list = [
        {
            "name": label,
            "path": "drive:" + p.remote,
            "glyph": glyph
        },
        {
            "name": "Packed",
            "path": p.mount + "/tags"
        }
    ];
    const tags = p.rest[0] === "tags";
    let at = tags ? p.mount + "/tags" : p.mount;
    if (tags && p.rest.length >= 2) {
        const source = sourceOf(p.rest[1]);
        at += "/" + p.rest[1];
        list.push({
            "name": source ? baseName(source) : p.rest[1],
            "path": at
        });
    }
    const v = version(path, p, sourceOf);
    if (v) {
        at = v.start;
        list.push({
            "name": versionName(p.rest[2]),
            "path": at
        });
    }
    for (const part of path.slice(at.length).split("/")) {
        if (part === "")
            continue;
        at += "/" + part;
        list.push({
            "name": part,
            "path": at
        });
    }
    return list;
}

// What a listing of `dir` shows of an entry: the tags are Isla's backups
// (by their folder's name), a backup's versions by their time; restic's
// other folders stay hidden at the mount and among the tags.
function entryName(dir, root, name, sourceOf) {
    const p = parse(dir, root);
    if (!p || p.rest[0] !== "tags" || p.rest.length > 2)
        return name;
    if (p.rest.length === 2)
        return versionName(name);
    const source = sourceOf(name);
    return source ? baseName(source) : name;
}

function shows(dir, root, name) {
    const p = parse(dir, root);
    if (!p || p.rest.length > 1)
        return true;
    return p.rest.length === 0 ? name === "tags" : (p.rest[0] !== "tags" || idOfTag(name) !== "");
}

// A tag folder's dim line: the backed up folder ("~/Videos/trip-edit"
// once shortened), or "".
function sourceNote(dir, root, name, sourceOf) {
    const p = parse(dir, root);
    return p && p.rest.length === 1 && p.rest[0] === "tags" ? sourceOf(name) : "";
}
