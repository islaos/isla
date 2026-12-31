pragma Singleton
pragma ComponentBehavior: Bound

// A saved screenshot's notification (Capture's shots, Annotate's Done): Open (Isla Viewer), Edit (Annotate on the file) and Folder, answered here while it waits.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.apps.viewer
import qs.services.core

// One `notify-send --wait` per shot, as the old isla-screenshot had: it blocks
// (no CPU) until the notification is answered or closed, and its answer
// comes back here, so Edit opens Annotate in this island without an IPC
// round trip. A restarted island drops the waits: their buttons then do
// nothing. Open (and a click on the banner) shows the shot in Isla Viewer
// with the rest of its folder around it, or, when the viewer does not
// open it (no player, locked), the file through xdg-open, as before the
// viewer; Folder goes to xdg-open (ISLA_XDG_OPEN in the sandbox).
Singleton {
    id: root

    readonly property string opener: Quickshell.env("ISLA_XDG_OPEN") || "xdg-open" // i18n: not text

    // `title` "Screenshot captured" or "Annotated screenshot"; `where`
    // the folder's label ("Pictures/Screenshots").
    function show(path, folder, title, where) {
        const wait = notice.createObject(root, {
            path: path,
            folder: folder,
            // The app name is what Do not disturb and mutes know the notice by.
            command: ["notify-send", "--app-name=Screenshot", "--icon=" + path, "--hint=string:image-path:" + path] // i18n: not text
            .concat(["--action=default=" + qsTrId("annotate.shotNotice.open"), "--action=edit=" + qsTrId("annotate.shotNotice.edit"), "--action=folder=" + qsTrId("annotate.shotNotice.folder"), "--wait", title, qsTrId("annotate.shotNotice.copiedAndSavedTo").arg(where)]) // i18n: not text
        });
        wait.running = true;
    }

    function act(action, path, folder) {
        if (action === "default") {
            if (Viewer.open(path, Hyprland.focusedMonitor?.name ?? "") !== "opened")
                AppLaunch.run([opener, path]);
        } else if (action === "edit")
            Annotate.open(Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "", path, "", true);
        else if (action === "folder")
            AppLaunch.run([opener, folder]);
    }

    Component {
        id: notice

        Process {
            id: wait

            property string path
            property string folder

            stdout: StdioCollector {
                id: answer

                onStreamFinished: root.act(answer.text.trim(), wait.path, wait.folder)
            }
            onRunningChanged: if (!wait.running)
                Qt.callLater(wait.destroy)
        }
    }
}
