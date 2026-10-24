// The wallpaper folder's images, sorted by name and watched: their paths, names and modification times.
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
    // [{path, name, mtime}] in name order, [] until the folder is known.
    readonly property var images: {
        const out = [];
        if (!model.ready)
            return out;
        for (let i = 0; i < model.count; i++)
            out.push({
                path: String(model.get(i, "filePath")),
                name: String(model.get(i, "fileBaseName")),
                mtime: Math.floor(Number(model.get(i, "fileModified")) / 1000)
            });
        return out;
    }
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

        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG", "*.WEBP"]
        showDirs: false
        showHidden: false
        sortField: FolderListModel.Name
    }
}
