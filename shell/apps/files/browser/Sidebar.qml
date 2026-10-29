pragma ComponentBehavior: Bound

// The Desk's places column: home, recent, user folders and bookmarks, drives, trash and scanner, as drop targets.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui.scroll

// The Desk's places column: Home and Recent, the user folders and the
// bookmarks (GTK's; right click one to remove it), drives and mounts
// (free space, eject; unmounted drives mount on click), Trash with its
// count, and the scanner. Every place with a path takes drops: files
// dragged onto it move there (Shift copies), onto Trash they are trashed.
// The current folder's file system usage sits at the bottom. Each place
// is a PlaceRow.
Rectangle {
    id: bar

    required property var desk

    readonly property var groups: {
        const top = [], folders = [], drives = [];
        let trash = null;
        for (const place of Files.places) {
            if (place.kind === "home" || place.kind === "recent")
                top.push(place);
            else if (place.kind === "user" || place.kind === "bookmark")
                folders.push(place);
            else if (place.kind === "trash")
                trash = place;
            else
                drives.push(place);
        }
        if (trash)
            drives.push(trash);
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

    function pathOf(place) {
        if (place.kind === "recent")
            return "recent:";
        if (place.kind === "trash")
            return "trash:";
        return place.path;
    }

    function activate(place) {
        if (place.kind === "scanner") {
            desk.openScanner();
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

    function isCurrent(place) {
        if (place.kind === "scanner")
            return desk.scanning;
        return !desk.scanning && !desk.searching && pathOf(place) === desk.folder.path;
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
        visible: bar.desk.folder.total > 0 && !bar.desk.folder.isVirtual

        Text {
            width: parent.width
            text: Files.formatSize(bar.desk.folder.free) + " free of " + Files.formatSize(bar.desk.folder.total)
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: Theme.fill

            Rectangle {
                width: bar.desk.folder.total > 0 ? parent.width * (1 - bar.desk.folder.free / bar.desk.folder.total) : 0
                height: parent.height
                radius: 2
                color: Theme.inkDim
            }
        }
    }
}
