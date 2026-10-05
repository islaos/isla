//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import qs.files

// Dev harness for the picker, Quick Look, print and scan, without
// WebEngine: a fake WhatsApp pill with the picker's second body under it
// (driven by a fake FileDialogRequest that logs its answer), and a
// Desk-sized black panel hosting PrintSheet and ScanView. The symlinks
// next to this file make `qs.*` resolve from here; ISLA_FILES_BIN points
// at a core build.
//
//   qs -p files/dev/pick.qml
//
// Drive it over IPC (`qs -p files/dev/pick.qml ipc call pickdev <fn> ...`):
//   pick "image/*,video/*" true     a request (types, multiple); "" = any
//   go <dir>                         show a folder in the tray
//   key <Left|Space|shift+Space|Return|Escape|a|...>  to what has focus
//   open quicklook <path>  open print <path,path>  open scan <folder>
//   mode pick|desk, shot <name> (/tmp/FilesPickQml/<name>.png), state
ShellRoot {
    id: harness

    property string mode: "pick"
    property real factor: 0.8
    property QtObject request: null
    property var answer: null

    function makeRequest(types, multiple) {
        if (request !== null)
            request.dialogReject();
        request = fakeRequest.createObject(harness, {
            "acceptedMimeTypes": types,
            "mode": multiple ? 1 : 0
        });
    }

    // What has the keyboard: an open sheet first, then the mode's view.
    function keyTarget() {
        if (look.open)
            return look;
        if (printSheet.open)
            return printSheet;
        if (harness.mode === "desk" && scanLoader.item)
            return scanLoader.item;
        return bud.tray;
    }

    FloatingWindow {
        id: win

        title: "Isla Files pick harness"
        implicitWidth: 1000
        implicitHeight: 860
        color: "#3a3d44"

        Item {
            id: stage

            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#4a5160"
                    }
                    GradientStop {
                        position: 1
                        color: "#23262d"
                    }
                }
            }

            Item {
                anchors.fill: parent
                visible: harness.mode === "pick"

                // Stands in for WhatsApp; Quick Look opens over it.
                Rectangle {
                    id: pill

                    x: Math.round((parent.width - width) / 2)
                    width: Math.round(900 * harness.factor)
                    height: Math.round(620 * harness.factor)
                    color: Theme.pill
                    bottomLeftRadius: 28
                    bottomRightRadius: 28

                    Text {
                        anchors.centerIn: parent
                        text: harness.request !== null ? "WhatsApp waits for files" : (harness.answer === null ? "No request" : "Answered: " + JSON.stringify(harness.answer))
                        width: parent.width - 60
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WrapAnywhere
                        font.family: Theme.font
                        font.pixelSize: 14
                        color: Theme.inkDim
                        renderType: Text.NativeRendering
                    }
                }

                PickBud {
                    id: bud

                    x: pill.x
                    y: pill.height
                    width: pill.width
                    open: harness.request !== null
                    trayHeight: Math.round(230 * harness.factor)
                    tray.request: harness.request
                    tray.multiple: harness.request !== null && harness.request.mode === 1
                    tray.factor: harness.factor
                    tray.previewHost: pill
                }

                Connections {
                    target: bud.tray

                    function onAnswered(paths) {
                        const request = harness.request;
                        harness.request = null;
                        if (paths === null)
                            request.dialogReject();
                        else
                            request.dialogAccept(paths);
                    }
                }
            }

            Rectangle {
                id: desk

                x: Math.round((parent.width - width) / 2)
                width: Math.round(1040 * harness.factor * 1.1)
                height: Math.round(680 * harness.factor * 1.1)
                visible: harness.mode === "desk"
                color: Theme.pill
                bottomLeftRadius: 28
                bottomRightRadius: 28

                Loader {
                    id: scanLoader

                    anchors.fill: parent
                    active: false

                    sourceComponent: ScanView {
                        onOpenFolder: path => console.log("pickdev: openFolder", path)
                        onClosed: scanLoader.active = false
                    }
                }

                PrintSheet {
                    id: printSheet

                    hold: true
                }
            }

            QuickLook {
                id: look

                parent: harness.mode === "pick" ? pill : desk
            }
        }
    }

    Component {
        id: fakeRequest

        QtObject {
            property var acceptedMimeTypes: []
            property int mode: 0

            function dialogAccept(paths) {
                console.log("pickdev: dialogAccept", JSON.stringify(paths));
                harness.answer = paths;
            }

            function dialogReject() {
                console.log("pickdev: dialogReject");
                harness.answer = "rejected";
            }
        }
    }

    IpcHandler {
        target: "pickdev"

        function pick(types: string, multiple: bool): void {
            harness.mode = "pick";
            harness.makeRequest(types === "" ? [] : types.split(","), multiple);
            bud.tray.forceActiveFocus();
        }

        function mode(name: string): void {
            harness.mode = name;
        }

        // Shows `path` in the tray, as if it were a place chip.
        function go(path: string): void {
            bud.tray.go(path);
        }

        // Puts comma separated paths on the shelf (run the harness with a
        // scratch XDG_STATE_HOME so the real shelf stays untouched).
        function shelf(paths: string): void {
            Files.shelfAdd(paths.split(","));
        }

        // Prints from the open sheet, only ever as held jobs (they wait in
        // the queue until cancelled). `pages` sets a range first ("" = all).
        function submitHeld(pages: string): string {
            if (!printSheet.open || !printSheet.hold)
                return "refused";
            printSheet.allPages = pages === "";
            printSheet.pages = pages;
            if (!printSheet.canPrint)
                return "invalid";
            printSheet.submit();
            return "sent";
        }

        function cancelJobs(): void {
            for (const job of printSheet.jobs)
                if (job.job > 0 && !printSheet.ended(job.state))
                    printSheet.cancelJob(job.job);
        }

        // `open quicklook|print|scan <arg>`. Not `show`: the qs CLI takes
        // that word as its own `ipc show` subcommand.
        function open(what: string, arg: string): void {
            if (what === "quicklook") {
                Files.request("list", {
                    "path": Files.parentOf(arg),
                    "hidden": false
                }, (ok, result) => {
                    if (!ok) {
                        console.warn("pickdev:", result);
                        return;
                    }
                    const entries = result.entries.filter(e => !e.dir);
                    look.show(entries, Math.max(0, entries.findIndex(e => e.path === arg)));
                });
            } else if (what === "print") {
                harness.mode = "desk";
                printSheet.show(arg.split(","));
            } else if (what === "scan") {
                harness.mode = "desk";
                scanLoader.active = true;
                if (arg !== "")
                    scanLoader.item.folder = arg;
                scanLoader.item.forceActiveFocus();
            }
        }

        // Feeds the focused view's key handler a synthetic key. Prefix with
        // "shift+" or "ctrl+"; a single character types it.
        function key(name: string): string {
            let mods = 0;
            let rest = name;
            while (rest.indexOf("+") > 0) {
                const m = rest.substring(0, rest.indexOf("+"));
                rest = rest.substring(rest.indexOf("+") + 1);
                if (m === "shift")
                    mods |= Qt.ShiftModifier;
                if (m === "ctrl")
                    mods |= Qt.ControlModifier;
            }
            const single = rest.length === 1;
            const code = single ? rest.toUpperCase().charCodeAt(0) : Qt["Key_" + rest];
            const event = {
                "key": code,
                "modifiers": mods,
                "text": single ? rest : ""
            };
            return harness.keyTarget().handleKey(event) ? "handled" : "passed";
        }

        function shot(name: string): void {
            stage.grabToImage(result => {
                result.saveToFile("/tmp/FilesPickQml/" + name + ".png");
                console.log("pickdev: saved", name);
            });
        }

        function state(): string {
            const t = bud.tray;
            return JSON.stringify({
                "available": Files.available,
                "failed": Files.failed,
                "place": t.place,
                "folder": t.folder,
                "chips": t.chips.map(c => c.label),
                "filter": t.filtering ? t.typesLabel : "All files",
                "entries": t.entries.length,
                "first": t.entries.slice(0, 6).map(e => e.name),
                "cursor": t.cursor,
                "selected": t.selected.map(e => e.name),
                "answer": harness.answer,
                "look": look.open ? look.entry.name : (t.previewing ? "tray: open" : null),
                "print": printSheet.open ? {
                    "printers": printSheet.printers.map(p => p.name + ":" + p.state),
                    "printer": printSheet.printer,
                    "options": printSheet.options,
                    "jobs": printSheet.jobs
                } : null,
                "scan": scanLoader.item ? {
                    "scanners": scanLoader.item.scanners,
                    "caps": scanLoader.item.caps,
                    "error": scanLoader.item.error
                } : null
            });
        }
    }
}
