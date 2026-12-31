// The Desk's breadcrumb path bar, which turns into a completing path field on Ctrl+L.
import QtQuick
import qs.apps.files
import qs.apps.files.browser.path
import qs.services.demo
import "../cloud/drive-paths.js" as DrivePaths
import "path/crumbs.js" as Crumbs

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
        const named = path === "recent:" ? qsTrId("files.pathBar.recent") : (path === "trash:" ? qsTrId("files.pathBar.trash") : "");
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
        return Crumbs.local(path, Files.home);
    }

    function edit() {
        if (desk.folder.isVirtual)
            field.text = "~/";
        else
            field.text = Files.tilde(desk.folder.path) + (desk.folder.path === "/" ? "" : "/");
        editing = true;
        field.focusEnd();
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
            desk.toast(qsTrId("files.pathBar.typeAnAbsolutePathOr"));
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
            field.focusEnd();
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

                Crumb {
                    height: crumbRow.height
                    last: index === bar.crumbs.length - 1
                    desk: bar.desk
                    onEditRequested: bar.edit()
                }
            }
        }

        CrumbFade {
            height: parent.height
            visible: crumbRow.x < 0
        }

        // Double-click on the empty part of the bar edits too.
        MouseArea {
            anchors.left: crumbRow.right
            anchors.right: parent.right
            height: parent.height
            onDoubleClicked: bar.edit()
        }
    }

    PathField {
        id: field

        anchors.fill: parent
        visible: bar.editing
        editing: bar.editing
        revealed: Demo.reveals(bar.expand(text))
        onAccepted: bar.go()
        onCancelled: bar.stopEditing()
        onCompleteRequested: bar.complete()
        onBlurred: bar.editing = false
    }
}
