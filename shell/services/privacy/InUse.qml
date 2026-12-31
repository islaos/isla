pragma Singleton

// What uses the microphone, a camera or the screen right now, by app, with since when: the pill's in-use dots and the Control center's "In use" group read it.
import QtQuick
import Quickshell
import qs.services.audio

// The microphone is Captures (PipeWire capture streams). A camera is an
// app reading one through PipeWire (VideoUses) or holding a video device
// open itself (CameraHolders, isla-system's inotify watch); the same app
// both ways is one row. A screen share is an app reading
// xdg-desktop-portal-hyprland's stream (VideoUses). Every source is event
// driven, so this updates only when one of them changes, and never ticks.
// Only app names and since-times leave here: never what is recorded,
// filmed or shared.
Singleton {
    id: root

    readonly property bool mic: Captures.streams.length > 0 || forced.includes("mic")
    // [{app, since}], since in ms, oldest first.
    property var cameras: []
    property var screens: []
    readonly property bool camera: cameras.length > 0 || forced.includes("camera")
    readonly property bool screen: screens.length > 0 || forced.includes("screen")
    readonly property bool any: mic || camera || screen
    // Dev only (isladevinuse, ISLA_DEV=1): kinds whose dot shows with no
    // app behind it, so the perf tools time a dot sliding in from an IPC
    // call. Always empty otherwise.
    property var forced: []

    // When each use (by key) first showed.
    property var seen: ({})

    // "13:52", as the microphone rows say it.
    function sinceText(ms) {
        return Qt.formatTime(new Date(ms), "HH:mm"); // i18n: not text
    }

    // One row per app, since its earliest use.
    function byApp(uses, now, firsts) {
        const rows = [];
        for (const u of uses) {
            const at = seen[u.key] ?? now;
            firsts[u.key] = at;
            const row = rows.find(r => r.app === u.app);
            if (row)
                row.since = Math.min(row.since, at);
            else
                rows.push({
                    app: u.app,
                    since: at
                });
        }
        return rows.sort((a, b) => a.since - b.since || a.app.localeCompare(b.app));
    }

    function update() {
        const now = Date.now();
        const firsts = {};
        const cams = byApp(VideoUses.cameras.concat(CameraHolders.holders), now, firsts);
        const shares = byApp(VideoUses.screens, now, firsts);
        seen = firsts;
        if (JSON.stringify(cams) !== JSON.stringify(cameras))
            cameras = cams;
        if (JSON.stringify(shares) !== JSON.stringify(screens))
            screens = shares;
    }

    Component.onCompleted: update()

    Connections {
        target: VideoUses

        function onCamerasChanged() {
            root.update();
        }

        function onScreensChanged() {
            root.update();
        }
    }

    Connections {
        target: CameraHolders

        function onHoldersChanged() {
            root.update();
        }
    }
}
