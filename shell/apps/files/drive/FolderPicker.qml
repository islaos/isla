pragma ComponentBehavior: Bound

// A small Drive folder picker: walk an account's folders, make one, and choose where something goes.
import QtQuick
import qs.apps.files
import qs.apps.files.sheets
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// pick(remote, dir, verb, then) lists `dir` (a path inside the account,
// "" for its root) and calls then(remote, dir) with the folder chosen.
Sheet {
    id: sheet

    property string remote: ""
    property string dir: ""
    property string verb: "Choose"
    property var then: null
    property var folders: []
    property string error: ""
    property bool loading: false
    readonly property string drivePath: "drive:" + remote + (dir ? "/" + dir : "")

    function pick(newRemote, newDir, newVerb, callback) {
        verb = newVerb;
        then = callback;
        newName.text = "";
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
                sheet.error = result === "drive:offline" ? "No internet connection" : (result === "drive:signedOut" ? Files.drive.labelOf(sheet.remote) + " is signed out" : String(result));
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
        const name = newName.text.trim();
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
        newName.text = "";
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
        title: "Choose a folder in Drive"
        sub: Files.drive.labelOf(sheet.remote)
    }

    Row {
        visible: Files.drive.accounts.length > 1
        spacing: 8

        Repeater {
            model: Files.drive.accounts

            DeskButton {
                required property var modelData

                implicitHeight: 30
                fontSize: 12
                text: modelData.name
                primary: modelData.device === sheet.remote
                onClicked: sheet.go(modelData.device, "")
            }
        }
    }

    Item {
        width: parent.width
        height: 30

        IconButton {
            id: upButton

            anchors.verticalCenter: parent.verticalCenter
            diameter: 28
            glyph: FileIcons.up
            label: "Up"
            available: sheet.dir !== ""
            onClicked: sheet.up()
        }
        Text {
            anchors.left: upButton.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: [Files.drive.labelOf(sheet.remote)].concat(sheet.dir ? sheet.dir.split("/") : []).join(" / ")
            elide: Text.ElideLeft
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Medium
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    Rectangle {
        width: parent.width
        height: 216
        radius: 12
        color: Theme.fill
        clip: true

        ListView {
            anchors.fill: parent
            anchors.margins: 4
            model: sheet.folders
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row

                required property string modelData

                width: ListView.view.width
                height: 34
                radius: 8
                color: hover.containsMouse ? Theme.fillHover : "transparent"

                Glyph {
                    id: folderMark

                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: FileIcons.kinds.folder
                    size: 16
                    color: FileIcons.tints.folder
                }
                Text {
                    anchors.left: folderMark.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(13)
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                MouseArea {
                    id: hover

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sheet.enter(row.modelData)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            width: parent.width - 40
            horizontalAlignment: Text.AlignHCenter
            visible: sheet.folders.length === 0
            text: sheet.loading ? "Loading\u2026" : (sheet.error || "No folders here")
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: sheet.error ? Theme.danger : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    Item {
        width: parent.width
        height: 42

        Rectangle {
            anchors.left: parent.left
            anchors.right: buttons.left
            anchors.rightMargin: 12
            anchors.bottom: parent.bottom
            height: 34
            radius: 17
            color: Theme.input

            TextInput {
                id: newName

                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                selectionColor: Theme.accent
                selectedTextColor: Theme.inkOnAccent
                selectByMouse: true
                renderType: Theme.textRendering
                Keys.onReturnPressed: event => {
                    sheet.make();
                    event.accepted = true;
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: newName.text === ""
                    text: "New folder name"
                    font: newName.font
                    color: Theme.inkFaint
                }
            }
        }

        Row {
            id: buttons

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8

            DeskButton {
                text: newName.text.trim() ? "Create" : "Cancel"
                onClicked: newName.text.trim() ? sheet.make() : sheet.open = false
            }
            DeskButton {
                text: sheet.verb
                primary: true
                available: !sheet.loading && sheet.error === ""
                onClicked: sheet.choose()
            }
        }
    }
}
