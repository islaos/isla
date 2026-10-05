//@ pragma UseQApplication

import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import qs.files

// Dev harness: the Files Desk in a plain floating window, hung from a black
// island shape at the size the real island gives it. The symlinks next to
// this file make `qs.*` resolve from here.
//
//   ISLA_FILES_BIN=<core> qs -p files/dev/desk.qml
//   FILES_DEV_FACTOR=0.85 ...                         a smaller monitor
//   FILES_DEV_PATH=/some/dir ...                      start there
//
// Drive it over IPC (`qs -p files/dev/desk.qml ipc call filesdev <fn> <arg>`):
//   open <path>      navigate the desk
//   key <name>       a real key press in the window: "Down", "ctrl+a",
//                    "shift+Delete", "F2", "a" (single characters type)
//   type <text>      types each character
//   click <x> <y>, rclick <x> <y>, dclick <x> <y>   window coordinates
//   drag <x1> <y1> <x2> <y2>  press, move in steps, release (shift: dragShift)
//   ctrlclick <x> <y>
//   factor <n>       rescale the desk
//   shot <name>      writes /tmp/FilesDeskQml/<name>.png
//   state            JSON summary of the desk
ShellRoot {
    id: harness

    FloatingWindow {
        id: win

        title: "Isla Files harness"
        implicitWidth: 1120
        implicitHeight: 760
        color: "#2b2f37"

        Item {
            id: stage

            anchors.fill: parent

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#3c4250"
                    }
                    GradientStop {
                        position: 1
                        color: "#1d2026"
                    }
                }
            }

            IslaShape {
                id: shape

                x: Math.round((stage.width - width) / 2)
                bodyWidth: files.implicitWidth
                bodyHeight: files.implicitHeight
                radius: files.radius

                Item {
                    id: body

                    // What IslaWindow's body offers its activities.
                    property var current: files

                    x: shape.shoulder
                    width: shape.bodyWidth
                    height: shape.bodyHeight
                    clip: true

                    FilesView {
                        id: files

                        output: Quickshell.screens[0]
                        anchors.fill: parent
                        Component.onCompleted: {
                            const f = Number(Quickshell.env("FILES_DEV_FACTOR") || 0);
                            if (f > 0)
                                factor = f;
                            const start = Quickshell.env("FILES_DEV_PATH");
                            if (start)
                                Qt.callLater(() => files.navigate(start));
                        }
                    }
                }
            }
        }

        // Real key and mouse events, delivered through the window like
        // the compositor's would be.
        TestEvent {
            id: input
        }
    }

    IpcHandler {
        target: "filesdev"

        function open(path: string): void {
            files.navigate(path);
        }

        function key(name: string): string {
            let mods = Qt.NoModifier;
            let rest = name;
            while (rest.length > 1 && rest.indexOf("+") > 0) {
                const m = rest.substring(0, rest.indexOf("+")).toLowerCase();
                rest = rest.substring(rest.indexOf("+") + 1);
                if (m === "shift")
                    mods |= Qt.ShiftModifier;
                else if (m === "ctrl")
                    mods |= Qt.ControlModifier;
                else if (m === "alt")
                    mods |= Qt.AltModifier;
            }
            if (rest.length === 1)
                input.keyClickChar(rest, mods, -1);
            else
                input.keyClick(Qt["Key_" + rest], mods, -1);
            return String(stage.Window.activeFocusItem);
        }

        function type(text: string): void {
            for (const c of text)
                input.keyClickChar(c, Qt.NoModifier, -1);
        }

        function click(x: int, y: int): void {
            input.mouseClick(stage, x, y, Qt.LeftButton, Qt.NoModifier, -1);
        }

        function ctrlclick(x: int, y: int): void {
            input.mouseClick(stage, x, y, Qt.LeftButton, Qt.ControlModifier, -1);
        }

        function rclick(x: int, y: int): void {
            input.mouseClick(stage, x, y, Qt.RightButton, Qt.NoModifier, -1);
        }

        function dclick(x: int, y: int): void {
            input.mouseDoubleClickSequence(stage, x, y, Qt.LeftButton, Qt.NoModifier, -1);
        }

        function drag(x1: int, y1: int, x2: int, y2: int): void {
            harness.dragTo(x1, y1, x2, y2, Qt.NoModifier);
        }

        function dragShift(x1: int, y1: int, x2: int, y2: int): void {
            harness.dragTo(x1, y1, x2, y2, Qt.ShiftModifier);
        }

        function factor(value: real): void {
            files.factor = value;
        }

        function shot(name: string): void {
            stage.grabToImage(result => {
                result.saveToFile("/tmp/FilesDeskQml/" + name + ".png");
                console.log("saved", name);
            });
        }

        function state(): string {
            return JSON.stringify({
                "path": files.folder.path,
                "entries": files.folder.entries.length,
                "error": files.folder.error,
                "selected": files.selectedPaths().map(p => p.slice(p.lastIndexOf("/") + 1)),
                "current": files.current,
                "renaming": files.renaming,
                "searching": files.searching,
                "shelf": Files.shelf.length,
                "clip": Files.clip,
                "jobs": Object.keys(Files.jobs).length,
                "available": Files.available,
                "focus": String(stage.Window.activeFocusItem),
                "size": [files.implicitWidth, files.implicitHeight],
                // Where the desk sits in the window, for click coordinates.
                "origin": [Math.round(files.mapToItem(stage, 0, 0).x), Math.round(files.mapToItem(stage, 0, 0).y)],
                "stage": [stage.width, stage.height],
                "overlays": files.openOverlays(),
                "names": files.folder.entries.map(e => e.name)
            });
        }
    }

    function dragTo(x1, y1, x2, y2, mods) {
        input.mousePress(stage, x1, y1, Qt.LeftButton, mods, -1);
        const steps = 12;
        for (let i = 1; i <= steps; i++)
            input.mouseMove(stage, x1 + (x2 - x1) * i / steps, y1 + (y2 - y1) * i / steps, 10, Qt.LeftButton, mods);
        input.mouseRelease(stage, x2, y2, Qt.LeftButton, mods, -1);
    }
}
