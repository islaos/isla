// What SetupSheet asks the core about its backup: the folder's size and whether the Drive folder exists.
import QtQuick
import qs.apps.files

QtObject {
    id: probe

    property string source: ""
    property string remote: ""
    property string dest: ""
    // `du` of the folder: {size, files}, or null while measuring.
    property var size: null
    // Whether `dest` already exists in the account: true, false, or null.
    property var exists: null

    function measure() {
        size = null;
        const path = source;
        Files.request("du", {
            "path": path
        }, (ok, result) => {
            if (ok && probe.source === path)
                probe.size = result;
        });
    }

    // Asks whether the folder in Drive is there already.
    function look() {
        exists = null;
        const path = "drive:" + remote + "/" + dest;
        Files.request("list", {
            "path": path,
            "hidden": false,
            "page": 1
        }, ok => {
            if (path === "drive:" + probe.remote + "/" + probe.dest)
                probe.exists = ok;
        });
    }
}
