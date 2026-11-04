// The Desk's breadcrumb path bar, which turns into a completing path field on Ctrl+L.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import "../cloud/drive-paths.js" as DrivePaths

// Where the Desk is: breadcrumb buttons from Home (or /, or a Google
// account and its My Drive) down to the current folder, the last one lit.
// A click navigates, a drop on a crumb moves the dragged files there (a
// Drive crumb copies them). Double-click or Ctrl+L turns it into a
// path field: Tab completes through the core, Enter goes, Esc gives up.
// In demo mode the crumbs past Home (or /) and the typed path blur outside
// ~/Demo.
Item {
    id: bar

    required property var desk
    property bool editing: false

    readonly property var crumbs: {
        const path = desk.folder.path;
        const named = path === "recent:" ? "Recent" : (path === "trash:" ? "Trash" : "");
        if (named !== "")
            return [
                {
                    "name": named,
                    "path": path
                }
            ];
        if (path === "")
            return [];
        if (desk.folder.isDrive || desk.folder.isPacked)
            return desk.folder.isPacked ? Files.drive.packed.crumbs(path, Files.drive.labelOf(desk.folder.packedRemote), FileIcons.gdrive) : DrivePaths.crumbs(path, desk.folder.driveLabel, FileIcons.gdrive);
        const home = Files.home;
        let base, rest;
        if (path === home || path.startsWith(home + "/")) {
            base = {
                "name": "Home",
                "path": home
            };
            rest = path.slice(home.length);
        } else {
            base = {
                "name": "/",
                "path": "/"
            };
            rest = path;
        }
        const list = [base];
        let at = base.path === "/" ? "" : base.path;
        for (const part of rest.split("/")) {
            if (part === "")
                continue;
            at += "/" + part;
            list.push({
                "name": part,
                "path": at
            });
        }
        return list;
    }

    function edit() {
        if (desk.folder.isVirtual)
            field.text = "~/";
        else
            field.text = Files.tilde(desk.folder.path) + (desk.folder.path === "/" ? "" : "/");
        editing = true;
        field.forceActiveFocus();
        field.cursorPosition = field.text.length;
    }

    function stopEditing() {
        if (!editing)
            return;
        editing = false;
        desk.refocus();
    }

    function expand(text) {
        let path = text.trim();
        if (path === "~" || path.startsWith("~/"))
            path = Files.home + path.slice(1);
        if (path.length > 1 && path.endsWith("/"))
            path = path.slice(0, -1);
        return path;
    }

    function go() {
        const path = expand(field.text);
        if (!path.startsWith("/")) {
            desk.toast("Type an absolute path or one starting with ~");
            return;
        }
        editing = false;
        desk.navigate(path);
        desk.refocus();
    }

    // Completes the last path component with the core's first match; a
    // unique folder match gets its slash so the next Tab goes deeper.
    function complete() {
        Files.request("complete", {
            "prefix": field.text
        }, (ok, result) => {
            if (!ok || !bar.editing || result.matches.length === 0)
                return;
            const names = result.matches.map(m => m.name);
            let common = names[0];
            for (const name of names)
                while (!name.startsWith(common))
                    common = common.slice(0, -1);
            const dir = Files.tilde(result.dir);
            const prefix = dir === "/" ? "/" : dir + "/";
            const single = result.matches.length === 1 && result.matches[0].dir;
            field.text = prefix + common + (single ? "/" : "");
            field.cursorPosition = field.text.length;
        });
    }

    implicitHeight: 34

    Item {
        id: crumbView

        anchors.fill: parent
        visible: !bar.editing
        clip: true

        Row {
            id: crumbRow

            x: Math.min(0, crumbView.width - width)
            height: parent.height
            spacing: 2

            Repeater {
                model: bar.crumbs

                Row {
                    id: crumb

                    required property var modelData
                    required property int index
                    readonly property bool last: index === bar.crumbs.length - 1

                    height: crumbRow.height
                    spacing: 2

                    Glyph {
                        visible: crumb.index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: FileIcons.chevron
                        size: 14
                        color: Theme.inkFaint
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: crumbContent.implicitWidth + 24
                        height: 30
                        radius: 15
                        color: drop.containsDrag ? Theme.accent : (crumb.last ? Theme.fillHover : (crumbMouse.containsMouse ? Theme.fill : "transparent"))

                        Row {
                            id: crumbContent

                            anchors.centerIn: parent
                            spacing: 6

                            Glyph {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !!crumb.modelData.glyph
                                text: crumb.modelData.glyph || ""
                                size: 14
                                color: label.color
                            }
                            Text {
                                id: label

                                anchors.verticalCenter: parent.verticalCenter
                                text: crumb.modelData.name
                                font.family: Theme.font
                                font.pixelSize: Theme.fs(14)
                                font.weight: crumb.last ? Font.Bold : Font.Normal
                                color: drop.containsDrag ? Theme.inkOnAccent : (crumb.last ? Theme.ink : Theme.inkDim)
                                renderType: Theme.textRendering
                                layer.enabled: crumb.index > 0 && !Demo.reveals(crumb.modelData.path)
                                layer.effect: DemoBlur {}
                            }
                        }

                        MouseArea {
                            id: crumbMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.desk.navigate(crumb.modelData.path)
                            onDoubleClicked: bar.edit()
                        }

                        DropArea {
                            id: drop

                            anchors.fill: parent
                            keys: ["isla-files"]
                            enabled: (!bar.desk.folder.isVirtual || crumb.modelData.path.startsWith("/") || DrivePaths.isDrive(crumb.modelData.path)) && !Files.drive.packed.isPacked(crumb.modelData.path)
                            onDropped: drag => {
                                bar.desk.dnd.dropOn(crumb.modelData.path);
                                drag.accept();
                            }
                        }
                    }
                }
            }
        }

        // Long paths keep their tail in view; the cut head fades into the
        // sheet instead of ending mid-letter.
        Rectangle {
            width: 28
            height: parent.height
            visible: crumbRow.x < 0
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Theme.sheet
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Theme.sheet, 0)
                }
            }
        }

        // Double-click on the empty part of the bar edits too.
        MouseArea {
            anchors.left: crumbRow.right
            anchors.right: parent.right
            height: parent.height
            onDoubleClicked: bar.edit()
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: bar.editing
        radius: height / 2
        color: Theme.fill
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.7)

        TextInput {
            id: field

            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            renderType: Theme.textRendering
            layer.enabled: bar.editing && !Demo.reveals(bar.expand(text))
            layer.effect: DemoBlur {}

            onActiveFocusChanged: {
                if (!activeFocus && bar.editing)
                    bar.editing = false;
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    bar.stopEditing();
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    bar.go();
                } else if (event.key === Qt.Key_Tab) {
                    bar.complete();
                } else {
                    return;
                }
                event.accepted = true;
            }
        }
    }
}
