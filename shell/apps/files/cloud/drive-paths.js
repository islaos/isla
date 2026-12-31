// Google Drive paths (drive:<remote>/<path>): the account, the parent folder and the path bar's crumbs.
.pragma library

function isDrive(path) {
    return typeof path === "string" && path.startsWith("drive:");
}

// "gdrive-pessoal" from "drive:gdrive-pessoal/Backup/desktop".
function remoteOf(path) {
    return isDrive(path) ? path.slice(6).split("/")[0] : "";
}

// The folder above `path`, or "" at an account's root.
function parentOf(path) {
    const cut = path.lastIndexOf("/");
    return isDrive(path) && cut > 6 ? path.slice(0, cut) : "";
}

// The account, "My Drive" (both the root), then each folder down to
// `path`; the account's crumb carries the Drive glyph.
function crumbs(path, label, glyph) {
    const root = "drive:" + remoteOf(path);
    const list = [
        {
            name: label,
            path: root,
            glyph: glyph,
        },
        {
            name: qsTrId("files.drivePaths.myDrive"),
            path: root,
        },
    ];
    let at = root;
    for (const part of path.slice(root.length).split("/")) {
        if (part === "") continue;
        at += "/" + part;
        list.push({
            name: part,
            path: at,
        });
    }
    return list;
}
