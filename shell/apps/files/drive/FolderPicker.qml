pragma ComponentBehavior: Bound

// A small Drive folder picker: walk an account's folders, make one, and choose where something goes.
import QtQuick
import qs.apps.files
import qs.apps.files.drive.folders
import qs.apps.files.sheets

// pick(remote, dir, verb, then) lists `dir` (a path inside the account,
// "" for its root) and calls then(remote, dir) with the folder chosen.
Sheet {
    id: sheet

    property string remote: ""
    property string dir: ""
    property string verb: qsTrId("files.folderPicker.choose")
    property var then: null
    property var folders: []
    property string error: ""
    property bool loading: false
    readonly property string drivePath: "drive:" + remote + (dir ? "/" + dir : "")

    function pick(newRemote, newDir, newVerb, callback) {
        verb = newVerb;
        then = callback;
        footer.text = "";
        open = true;
        go(newRemote, newDir);
    }

    function go(newRemote, newDir) {
        remote = newRemote;
        dir = newDir;
        folders = [];
        error = "";
        loading = true;
        const path = drivePath;
        Files.request("list", {
            "path": path,
            "hidden": false,
            "sort": {
                "key": "name"
            }
        }, (ok, result) => {
            if (path !== sheet.drivePath)
                return;
            sheet.loading = false;
            if (ok)
                sheet.folders = result.entries.filter(e => e.dir).map(e => e.name);
            else
                sheet.error = result === "drive:offline" ? qsTrId("files.folderPicker.noInternetConnection") : (result === "drive:signedOut" ? qsTrId("files.folderPicker.isSignedOut").arg(Files.drive.labelOf(sheet.remote)) : String(result));
        });
    }

    function enter(name) {
        go(remote, dir ? dir + "/" + name : name);
    }

    function up() {
        const i = dir.lastIndexOf("/");
        go(remote, i < 0 ? "" : dir.slice(0, i));
    }

    function make() {
        const name = footer.text.trim();
        if (name === "")
            return;
        Files.request("driveMkdir", {
            "dir": drivePath,
            "name": name
        }, (ok, result) => {
            if (ok)
                sheet.go(sheet.remote, String(result.path).slice(("drive:" + sheet.remote + "/").length));
            else
                sheet.error = String(result);
        });
        footer.text = "";
    }

    function choose() {
        const callback = then;
        open = false;
        then = null;
        if (callback)
            callback(remote, dir);
    }

    cardWidth: 440
    onDismissed: open = false
    onAccepted: choose()

    SheetHead {
        glyph: FileIcons.gdrive
        title: qsTrId("files.folderPicker.chooseAFolderInDrive")
        sub: Files.drive.labelOf(sheet.remote)
    }

    FolderAccounts {
        remote: sheet.remote
        onChosen: device => sheet.go(device, "")
    }

    FolderPath {
        width: parent.width
        remote: sheet.remote
        dir: sheet.dir
        onUp: sheet.up()
    }

    FolderList {
        width: parent.width
        folders: sheet.folders
        loading: sheet.loading
        error: sheet.error
        onEntered: name => sheet.enter(name)
    }

    FolderFooter {
        id: footer

        width: parent.width
        sheet: sheet
    }
}
