pragma Singleton

// Focus, the block of distracting sites and apps: root's status.json (what is blocked now, the window, the pause), read live, and the pause the user writes.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.system
import "focus.js" as Rules

// The system half is modules/focus (modules.isla.focus): focus-apply runs
// as root every minute and on each change of config.json or pause-until,
// rewrites /etc/hosts and writes status.json, { active, inWindow,
// pausedUntil, windowEnd, offUntil, sites, apps }, where sites and apps are what is
// blocked (the locked union during the window). Every view reads that;
// only the Settings page reads config.json (FocusConfig), to edit it. ISLA_FOCUS_DIR moves
// the folder (the sandbox, tests). With no status.json there is no
// system half: `installed` is false and the glance stays away.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("ISLA_FOCUS_DIR") || "/var/lib/focus" // i18n: not text
    readonly property int pauseSeconds: 900

    property bool installed: false
    property bool active: false
    property bool inWindow: false
    property real pausedUntil: 0
    property string windowEnd: ""
    // The last day of the time off running now ("YYYY-MM-DD"), else "".
    property string offUntil: ""
    property var sites: []
    property var apps: []
    // Seconds since the epoch: every second while a pause runs, else on
    // the minute.
    property real now: Clock.minute / 1000

    // Inside the window, blocked or paused: removing and narrowing wait.
    readonly property bool locked: installed && inWindow
    readonly property bool paused: installed && inWindow && !active && pausedUntil > now
    readonly property int pauseLeft: paused ? Math.max(0, Math.round(pausedUntil - now)) : 0

    // The blocked app for a window class, or null; only while blocking.
    function blockedApp(cls) {
        return active ? Rules.appFor(apps, cls) : null;
    }

    // Pauses the block for 15 minutes from now (after the Unlock wait).
    function pause() {
        if (!active)
            return;
        const until = Math.floor(Date.now() / 1000) + pauseSeconds;
        pauseFile.setText(until + "\n");
    }

    // Ends a pause: blocked again within a second.
    function resume() {
        pauseFile.setText("0\n");
    }

    function take(text) {
        let s = null;
        try {
            s = JSON.parse(text);
        } catch (e) {}
        installed = s !== null && typeof s === "object";
        active = installed && s.active === true;
        inWindow = installed && s.inWindow === true;
        pausedUntil = installed && Number.isFinite(s.pausedUntil) ? s.pausedUntil : 0;
        windowEnd = installed && typeof s.windowEnd === "string" ? s.windowEnd : "";
        offUntil = installed && typeof s.offUntil === "string" ? s.offUntil : "";
        sites = installed && Array.isArray(s.sites) ? s.sites.filter(x => typeof x === "string") : [];
        apps = installed && Array.isArray(s.apps) ? s.apps.filter(a => a && typeof a.class === "string") : [];
    }

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.installed && root.pausedUntil > Clock.minute / 1000 - 60
        onTriggered: root.now = Date.now() / 1000
        onRunningChanged: if (!running)
            root.now = Qt.binding(() => Clock.minute / 1000)
    }

    FileView {
        path: root.dir + "/status.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.take(text())
        onLoadFailed: root.take("")
    }

    FileView {
        id: pauseFile

        path: root.dir + "/pause-until"
        printErrors: false
    }
}
