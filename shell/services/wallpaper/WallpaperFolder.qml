// The wallpaper folder's images and videos, sorted by name and watched: their paths, names, kinds and modification times.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// FolderListModel lists the working directory while its folder is unset
// or missing, so the folder is checked first; a folder created later is
// found on the next `refresh()` (the Wallpaper page calls it on show).
Scope {
    id: root

    required property string dir
    // [{path, name, search, kind, mtime}] in name order, [] until the
    // folder is known; `search` the name in lower case (the picker's
    // search, made once per listing); `kind` "image" or "video" (mp4,
    // webm, mkv: by extension, for listing only; the player's checks
    // decide whether one plays).
    readonly property var entries: {
        const out = [];
        if (!model.ready)
            return out;
        for (let i = 0; i < model.count; i++) {
            const path = String(model.get(i, "filePath"));
            const name = String(model.get(i, "fileBaseName"));
            out.push({
                path: path,
                name: name,
                search: name.toLowerCase(),
                kind: /\.(mp4|webm|mkv)$/i.test(path) ? "video" : "image",
                mtime: Math.floor(Number(model.get(i, "fileModified")) / 1000)
            });
        }
        return out;
    }
    readonly property var images: entries.filter(e => e.kind === "image")
    readonly property var videos: entries.filter(e => e.kind === "video")
    readonly property bool exists: model.ready

    function refresh() {
        check.running = true;
    }

    onDirChanged: refresh()
    Component.onCompleted: refresh()

    Process {
        id: check

        command: ["test", "-d", root.dir]
        onExited: code => {
            if (code === 0)
                model.folder = "file://" + root.dir;
        }
    }

    FolderListModel {
        id: model

        readonly property bool ready: String(model.folder) === "file://" + root.dir && model.status === FolderListModel.Ready

        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP", "*.mp4", "*.webm", "*.mkv", "*.MP4", "*.WEBM", "*.MKV"]
        showDirs: false
        showHidden: false
        sortField: FolderListModel.Name
    }
}
