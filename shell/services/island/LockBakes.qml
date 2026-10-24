pragma ComponentBehavior: Bound

// The lock screen's backdrops, baked by the island ahead of any lock: each monitor's wallpaper blurred into $XDG_CACHE_HOME/isla/lock-SCREEN-KEY.png by isla-lock-bake, again whenever the wallpaper or the monitors change.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.lock

// So the lock never blurs as it comes up (the first lock-in used to stall
// 230 ms on its one blur): it finds the picture ready and only loads it.
// isla-lock-bake (ISLA_LOCK_BAKE, modules/lock) does the work in its own
// process at the lowest priority, and returns at once when the picture is
// current (the wallpaper's path, mtime and size, the screen's size), so a
// monitor that comes back costs nothing. shell.qml loads this only with
// the lock on.
Scope {
    id: root

    readonly property var baker: (Quickshell.env("ISLA_LOCK_BAKE") ?? "").trim().split(/\s+/).filter(w => w !== "")

    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: one

            required property ShellScreen modelData
            readonly property string wallpaper: LockWallpaper.pathFor(modelData.name)
            readonly property string key: [modelData.name, wallpaper, modelData.width, modelData.height].join(" ")
            property bool again: false

            function bake() {
                if (root.baker.length === 0 || wallpaper === "" || modelData.width <= 0)
                    return;
                if (baking.running) {
                    again = true;
                    return;
                }
                baking.command = root.baker.concat([modelData.name, wallpaper, String(modelData.width), String(modelData.height)]);
                baking.running = true;
            }

            onKeyChanged: Qt.callLater(bake)
            Component.onCompleted: Qt.callLater(bake)

            Process {
                id: baking

                onExited: code => {
                    if (code !== 0)
                        console.warn("isla: no lock backdrop for", one.modelData.name);
                    if (one.again) {
                        one.again = false;
                        one.bake();
                    }
                }
            }
        }
    }
}
