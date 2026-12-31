// The user's own palette file, ~/.config/isla/palette.json, watched: its parsed JSON, or why there is none.
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Read only while it is the source (`active`), so a file nobody uses costs
// nothing. A FileView stops watching a file that is missing, so its folder
// is watched too (a file system watcher, nothing at rest): the file
// appearing, or being replaced by an editor, reloads it. docs/themes.md,
// "Palette", is the format.
Scope {
    id: custom

    required property string dir
    property bool active: false
    // The parsed file, null while missing or broken.
    property var json: null
    // "" when it loaded, else what is wrong with it.
    property string problem: ""

    FileView {
        id: file

        path: custom.active ? custom.dir + "/palette.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                custom.json = JSON.parse(text());
                custom.problem = "";
            } catch (e) {
                custom.json = null;
                custom.problem = "palette.json is not valid JSON: " + e.message; // i18n: not text
            }
        }
        onLoadFailed: {
            custom.json = null;
            custom.problem = "No file yet: create ~/.config/isla/palette.json (see docs/themes.md)"; // i18n: not text
        }
    }

    FolderListModel {
        folder: "file://" + custom.dir
        nameFilters: ["palette.json"]
        showDirs: false
        showHidden: false
        onCountChanged: if (custom.active)
            file.reload()
    }
}
