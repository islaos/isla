pragma Singleton
pragma ComponentBehavior: Bound

// Brightness over DDC/CI through ddcutil: one detect, run in the background on first need and cached on disk, then a DdcMonitor per output.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.vpn
import "ddc.js" as Parse

// Nothing runs at startup: ensure() (a page or the Control center showing
// brightness, a brightness key) loads the cached bus map, or runs
// `ddcutil detect` in the background, and caches it in
// $XDG_CACHE_HOME/isla/ddc.json. It detects again, in the background,
// when the cache lacks a current screen or has it not answering (once per
// set of screens: a monitor asleep at the first detect, a moved cable, a
// detect before i2c access), when the screens change, and once per set of
// screens when a command on a cached bus fails. One detect at a time, never in a
// loop; while one is due, every monitor's queue waits (`paused`), since
// detect probes every bus. ISLA_DDCUTIL points the sandbox at
// tools/display/fake-ddcutil.sh.
Singleton {
    id: root

    readonly property string cli: Quickshell.env("ISLA_DDCUTIL") || "ddcutil"
    readonly property string cachePath: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/isla/ddc.json"

    // Connector -> { bus, ok } (ddc.js detect).
    property var displays: ({})
    // ddcutil missing or its detect failed: brightness stays out.
    property bool missing: false
    property bool detecting: false
    property bool ready: false
    readonly property var monitors: list.instances
    readonly property var usable: monitors.filter(m => m.available)
    // Some usable monitor has a known level (the Control center's row).
    readonly property bool known: usable.some(m => m.known)
    // A detect is due or running: monitors start nothing.
    readonly property bool paused: wanted || probing

    // Private: the cache was asked for, a detect waits for the monitors'
    // commands, a failure already detected again this session, and the
    // screens the last detect saw ("DP-2 DP-4").
    property bool started: false
    property bool wanted: false
    // A detect was started and has not reported back (set before the
    // process runs, so no monitor slips a command in while it starts).
    property bool probing: false
    property bool refreshDue: false
    property string failedFor: ""
    property string detectedFor: ""
    readonly property string screens: monitors.map(m => m.name).sort().join(" ")

    // The cache's path is set on first need, which loads it (or fails).
    function ensure() {
        started = true;
    }

    function monitor(name) {
        ensure();
        return monitors.find(m => m.name === name) ?? null;
    }

    // Reads every monitor's level again, as a view showing them opens
    // (once the bus map is in, if it is not yet).
    function refresh() {
        ensure();
        if (ready) {
            refreshDue = false;
            monitors.forEach(m => m.read());
        } else
            refreshDue = true;
    }

    // Every monitor at one level (the Control center's row).
    function setAll(pct) {
        usable.forEach(m => m.set(pct));
    }

    // Every monitor a step, each from its own level (read first if needed).
    function stepAll(dir) {
        usable.forEach(m => m.step(dir));
    }

    // The level the Control center's row shows: the first known monitor's
    // (0 with `known` false: the row is disabled then).
    function level() {
        const m = usable.find(m => m.known);
        return m ? m.value : 0;
    }

    // Asks for a detect; it starts once no monitor's command runs.
    function detect() {
        wanted = true;
        detecting = true;
        tryDetect();
    }

    function tryDetect() {
        if (!wanted || probing || monitors.some(m => m.proc.running))
            return;
        probing = true;
        wanted = false;
        detectedFor = screens;
        detectProc.start(["detect", "--brief"]);
    }

    // True when a detect starts: the first failure for this set of
    // screens (a later one marks the monitor broken until the next detect
    // or one retry on the next user action).
    function redetect() {
        if (failedFor === screens)
            return false;
        failedFor = screens;
        detect();
        return true;
    }

    // Once per set of screens: after the cache loads, when it lacks a
    // screen or has one not answering; and whenever the screens change
    // (a cable moved between ports keeps both names, on other buses).
    function check(changed) {
        if (!ready || paused || detectedFor === screens)
            return;
        if (changed || monitors.some(m => !(displays[m.name]?.ok)))
            detect();
    }

    function detectDone(out, code) {
        detecting = false;
        probing = false;
        if (code !== 0) {
            // A cache stays in use; without one, brightness stays out.
            missing = Object.keys(displays).length === 0;
            ready = true;
        } else {
            displays = Parse.detect(out);
            missing = false;
            ready = true;
            cache.setText(JSON.stringify({ displays: displays }));
        }
        // A monitor this detect found answering is no longer broken; what
        // waited goes out; one it found reads its level.
        monitors.forEach(m => {
            if (displays[m.name]?.ok)
                m.broken = false;
            m.resume();
        });
        refreshDue = false;
        monitors.filter(m => !m.known).forEach(m => m.read());
        // Screens that changed while it ran get their own detect.
        if (screens !== detectedFor)
            check(true);
    }

    onScreensChanged: check(true)

    Variants {
        id: list

        model: Quickshell.screens

        delegate: DdcMonitor {
            required property var modelData

            name: modelData.name
            ddc: root
        }
    }

    CliProcess {
        id: detectProc

        cli: root.cli
        onDone: (out, code) => root.detectDone(out, code)
    }

    FileView {
        id: cache

        path: root.started ? root.cachePath : ""
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                root.displays = JSON.parse(text()).displays ?? {};
                root.ready = true;
                root.check(false);
                if (root.refreshDue)
                    root.refresh();
            } catch (e) {
                root.detect();
            }
        }
        onLoadFailed: root.detect()
    }

    Process {
        running: root.started
        command: ["mkdir", "-p", root.cachePath.slice(0, root.cachePath.lastIndexOf("/"))]
    }
}
