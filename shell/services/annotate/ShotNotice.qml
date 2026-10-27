pragma Singleton
pragma ComponentBehavior: Bound

// A saved screenshot's notification (Capture's shots, Annotate's Done): Open, Edit (Annotate on the file) and Folder, answered here while it waits.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// One `notify-send --wait` per shot, as the old isla-screenshot had: it blocks
// (no CPU) until the notification is answered or closed, and its answer
// comes back here, so Edit opens Annotate in this island without an IPC
// round trip. A restarted island drops the waits: their buttons then do
// nothing. Open and Folder go to xdg-open (ISLA_XDG_OPEN in the sandbox).
Singleton {
    id: root

    readonly property string opener: Quickshell.env("ISLA_XDG_OPEN") || "xdg-open"

    // `title` "Screenshot captured" or "Annotated screenshot"; `where`
    // the folder's label ("Pictures/Screenshots").
    function show(path, folder, title, where) {
        const wait = notice.createObject(root, {
            path: path,
            folder: folder,
            command: ["notify-send", "--app-name=Screenshot", "--icon=" + path, "--hint=string:image-path:" + path, "--action=default=Open", "--action=edit=Edit", "--action=folder=Folder", "--wait", title, "Copied, and saved to " + where]
        });
        wait.running = true;
    }

    function act(action, path, folder) {
        if (action === "default")
            Quickshell.execDetached([opener, path]);
        else if (action === "edit")
            Annotate.open(Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "", path, "", true);
        else if (action === "folder")
            Quickshell.execDetached([opener, folder]);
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
