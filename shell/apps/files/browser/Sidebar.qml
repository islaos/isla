pragma ComponentBehavior: Bound

// The Desk's places column: home, recent, user folders and bookmarks, drives, trash, Google accounts and scanner, as drop targets.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui.scroll

// The Desk's places column: Home and Recent, the user folders and the
// bookmarks (GTK's; right click one to remove it), drives and mounts
// (free space, eject; unmounted drives mount on click), Trash with its
// count, the Google accounts (or one row to connect the first; not during
// a pick), and the scanner. Every place with a path takes drops: files
// dragged onto it move there (Shift copies), onto Trash they are trashed,
// onto an account they are copied once. The current folder's file system
// usage sits at the bottom, or the account's space on a Drive folder. Each
// place is a PlaceRow.
Rectangle {
    id: bar

    required property var desk
    // The account on screen, for the foot: its space as Google splits it.
    readonly property var account: desk.folder.drivePlace
    readonly property real free: account ? account.free || 0 : desk.folder.free
    readonly property real total: account ? account.total || 0 : desk.folder.total

    readonly property var groups: {
        const top = [], folders = [], drives = [], accounts = [];
        let trash = null;
        for (const place of Files.places) {
            if (place.kind === "home" || place.kind === "recent")
                top.push(place);
            else if (place.kind === "user" || place.kind === "bookmark")
                folders.push(place);
            else if (place.kind === "trash")
                trash = place;
            else if (place.kind === "cloud")
                accounts.push(place);
            else
                drives.push(place);
        }
        if (trash)
            drives.push(trash);
        if (!accounts.length)
            accounts.push({
                "name": "Connect account",
                "path": "",
                "icon": "plus",
                "kind": "connect",
                "mounted": true
            });
        const list = [
            {
                "title": "",
                "places": top
            }
        ];
        if (folders.length)
            list.push({
                "title": "Folders",
                "places": folders
            });
        if (drives.length)
            list.push({
                "title": "Drives",
                "places": drives
            });
        if (!desk.pick.picking)
            list.push({
                "title": "Google Drive",
                "places": accounts
            });
        list.push({
            "title": "Devices",
            "places": [
                {
                    "name": "Scanner",
                    "path": "",
                    "icon": "scanner",
                    "kind": "scanner",
                    "mounted": true
                }
            ]
        });
        return list;
    }

    // Where a place opens: a virtual folder, an account's root
    // (`drive:<remote>`), else its path; "" for the connect row.
    function pathOf(place) {
        if (place.kind === "recent")
            return "recent:";
        if (place.kind === "trash")
            return "trash:";
        if (place.kind === "cloud")
            return "drive:" + place.device;
        return place.path;
    }

    function activate(place) {
        if (place.kind === "scanner") {
            desk.openScanner();
        } else if (place.kind === "connect") {
            desk.overlays.openDriveConnect();
        } else if ((place.kind === "drive" || place.kind === "mount") && !place.mounted) {
            Files.request("mount", {
                "device": place.device
            }, (ok, result) => {
                if (ok)
                    bar.desk.navigate(result.path);
                else
                    bar.desk.toast("Could not mount " + place.name + ": " + result);
            });
        } else {
            desk.navigate(pathOf(place));
        }
    }

    // An account stays lit in any of its folders and its packed backups.
    function isCurrent(place) {
        if (place.kind === "scanner")
            return desk.scanning;
        if (place.kind === "connect" || desk.scanning || desk.searching)
            return false;
        if (place.kind === "cloud")
            return (desk.folder.isDrive && desk.folder.driveRemote === place.device) || desk.folder.packedRemote === place.device;
        return pathOf(place) === desk.folder.path;
    }

    color: Theme.raised
    radius: 20

    Flickable {
        id: flick

        anchors.fill: parent
        anchors.topMargin: 10
        anchors.bottomMargin: usage.height + 14
        contentHeight: groupColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: groupColumn

            width: flick.width

            Repeater {
                model: bar.groups

                Column {
                    id: group

                    required property var modelData

                    width: groupColumn.width

                    Text {
                        visible: group.modelData.title !== ""
                        x: 20
                        height: 30
                        verticalAlignment: Text.AlignBottom
                        bottomPadding: 6
                        text: group.modelData.title
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }

                    Repeater {
                        model: group.modelData.places

                        PlaceRow {
                            required property var modelData

                            width: group.width
                            desk: bar.desk
                            place: modelData
                            onMenuRequested: (x, y) => bar.desk.menus.openBookmarkMenu(x, y, modelData)
                            current: bar.isCurrent(modelData)
                            onActivated: bar.activate(modelData)
                        }
                    }
                }
            }
        }

        EdgeScroll {}
    }

    Column {
        id: usage

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 18
        spacing: 7
        visible: bar.total > 0 && (bar.account !== null || !bar.desk.folder.isVirtual)

        Text {
            width: parent.width
            text: Files.formatSize(bar.free) + " free of " + Files.formatSize(bar.total)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        // Used space; on an account Drive's part, then Gmail and Photos'.
        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: Theme.fill
            clip: true

            Row {
                height: parent.height

                Rectangle {
                    width: bar.total > 0 ? parent.parent.width * (bar.account ? (bar.account.used || 0) / bar.total : 1 - bar.free / bar.total) : 0
                    height: parent.height
                    radius: 2
                    color: bar.account ? Theme.ink : Theme.inkDim
                }
                Rectangle {
                    visible: bar.account !== null
                    width: bar.account && bar.total > 0 ? parent.parent.width * (bar.account.other || 0) / bar.total : 0
                    height: parent.height
                    radius: 2
                    color: Theme.inkFaint
                }
            }
        }
        Repeater {
            model: bar.account ? [["Drive ", bar.account.used, Theme.ink], ["Gmail and Photos ", bar.account.other, Theme.inkFaint]] : []

            Row {
                id: legend

                required property var modelData

                spacing: 6

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 8
                    height: 8
                    radius: 2
                    color: legend.modelData[2]
                }
                Text {
                    text: legend.modelData[0] + Files.formatSize(legend.modelData[1] || 0)
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }
            }
        }
    }
}
