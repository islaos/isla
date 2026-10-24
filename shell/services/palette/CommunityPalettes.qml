// Noctalia's community palettes from its offline cache (~/.local/state/noctalia/community-palettes): their names, and the chosen one's JSON.
import QtQuick
import Quickshell
import Qt.labs.folderlistmodel
import Quickshell.Io

// Isla does not ship them (their repository states no license): it reads
// the palettes Noctalia already downloaded, when that cache exists. Each is
// a file named after the palette, URL-encoded ("Ayu%20Blue.json"), in
// Noctalia's format ({dark: {mPrimary, ...}, light: {...}}). Only listed
// while `active`, so a hidden source costs nothing.
Scope {
    id: community

    required property string dir
    property bool active: false
    // The palette chosen, by name.
    property string chosen
    // The names in the cache, sorted (none until the folder is known).
    readonly property var names: {
        const out = [];
        if (String(folder.folder) !== "file://" + dir)
            return out;
        for (let i = 0; i < folder.count; i++)
            out.push(decodeURIComponent(String(folder.get(i, "fileBaseName"))));
        return out.sort((a, b) => a.localeCompare(b));
    }
    // The chosen palette's JSON, null while missing or broken; `missing`
    // once the cache has no usable file of that name.
    property var json: null
    property bool missing: false

    onChosenChanged: missing = false

    // FolderListModel lists the working directory while its folder is
    // missing, so the folder is checked first.
    Process {
        running: community.active
        command: ["test", "-d", community.dir]
        onExited: code => {
            if (code === 0)
                folder.folder = "file://" + community.dir;
        }
    }

    FolderListModel {
        id: folder

        nameFilters: ["*.json"]
        showDirs: false
        showHidden: false
    }

    FileView {
        path: community.active && community.chosen !== "" ? community.dir + "/" + encodeURIComponent(community.chosen) + ".json" : ""
        printErrors: false
        onLoaded: {
            try {
                community.json = JSON.parse(text());
                community.missing = false;
            } catch (e) {
                community.json = null;
                community.missing = true;
            }
        }
        onLoadFailed: {
            community.json = null;
            community.missing = true;
        }
    }
}
