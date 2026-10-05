// The Desk's places column: home, recent, user folders, drives, trash and scanner, as drop targets.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// The Desk's places column: Home and Recent, the user folders, drives and
// mounts (free space, eject; unmounted drives mount on click), Trash with
// its count, and the scanner. Every place with a path takes drops: files
// dragged onto it move there (Shift copies), onto Trash they are trashed.
// The current folder's file system usage sits at the bottom.
Rectangle {
    id: bar

    required property var desk

    readonly property var groups: {
        const top = [], folders = [], drives = [];
        let trash = null;
        for (const place of Files.places) {
            if (place.kind === "home" || place.kind === "recent")
                top.push(place);
            else if (place.kind === "user")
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

    color: Qt.alpha(Theme.ink, 0.045)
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
                        font.pixelSize: 11
                        color: Theme.inkFaint
                        renderType: Text.NativeRendering
                    }

                    Repeater {
                        model: group.modelData.places

                        Item {
                            id: row

                            required property var modelData
                            readonly property var place: modelData
                            readonly property bool current: bar.isCurrent(place)
                            readonly property bool dimmed: (place.kind === "drive" || place.kind === "mount") && !place.mounted
                            readonly property bool takesDrop: place.kind !== "recent" && place.kind !== "scanner" && !dimmed
                            // Drives say how full they are under the name.
                            readonly property bool showsSpace: (place.kind === "drive" || place.kind === "mount") && place.mounted === true && place.total > 0

                            width: group.width
                            height: showsSpace ? 44 : 34

                            Rectangle {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                radius: 10
                                color: drop.containsDrag && row.takesDrop ? Theme.accent : (row.current ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent"))

                                Glyph {
                                    id: icon

                                    x: 10
                                    width: 20
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: FileIcons.place(row.place.icon)
                                    size: 16
                                    color: drop.containsDrag && row.takesDrop ? Theme.onAccent : (row.dimmed ? Theme.inkFaint : Theme.ink)
                                }
                                Column {
                                    anchors.left: icon.right
                                    anchors.leftMargin: 10
                                    anchors.right: trailing.left
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter

                                    Text {
                                        width: parent.width
                                        text: row.place.name
                                        elide: Text.ElideRight
                                        font.family: Theme.font
                                        font.pixelSize: 14
                                        font.weight: row.current ? Font.Medium : Font.Normal
                                        color: icon.color
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        width: parent.width
                                        visible: row.showsSpace
                                        text: row.showsSpace ? Files.formatSize(row.place.free) + " free of " + Files.formatSize(row.place.total) : ""
                                        elide: Text.ElideRight
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        color: drop.containsDrag && row.takesDrop ? Theme.onAccent : Theme.inkFaint
                                        renderType: Text.NativeRendering
                                    }
                                }
                                Item {
                                    id: trailing

                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    width: Math.max(count.implicitWidth, eject.visible ? eject.width : 0)
                                    height: parent.height

                                    Text {
                                        id: count

                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: row.place.kind === "trash" && Files.trashCount > 0
                                        text: Files.trashCount
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        color: Theme.inkFaint
                                        renderType: Text.NativeRendering
                                    }
                                    IconButton {
                                        id: eject

                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: row.place.mounted === true && (row.place.canEject === true || row.place.removable === true) && (row.place.kind === "drive" || row.place.kind === "mount")
                                        diameter: 24
                                        glyph: FileIcons.eject
                                        label: "Eject " + row.place.name
                                        z: 1
                                        onClicked: bar.desk.eject(row.place)
                                    }
                                }
                            }

                            MouseArea {
                                id: rowMouse

                                // Under the row's content so the eject button gets its clicks.
                                z: -1
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: bar.activate(row.place)
                            }

                            DropArea {
                                id: drop

                                anchors.fill: parent
                                keys: ["isla-files"]
                                enabled: row.takesDrop
                                onDropped: drag => {
                                    if (row.place.kind === "trash")
                                        bar.desk.trashPaths(bar.desk.dragPaths);
                                    else
                                        bar.desk.dropOn(row.place.path);
                                    drag.accept();
                                }
                            }
                        }
                    }
                }
            }
        }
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
            font.pixelSize: 11
            color: Theme.inkFaint
            renderType: Text.NativeRendering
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
