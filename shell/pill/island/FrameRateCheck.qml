// Logs an island's animation and frame rates against its monitor's refresh rate, and warns when they lag.
import QtQuick
import Quickshell.Io

// Qt Quick picks its render loop by graphics driver, and on NVIDIA under
// Wayland it falls back to the basic one, whose animations tick on a 16 ms
// timer whatever the monitor (docs/qt.md). shell.qml forces the threaded
// loop; this check puts the result in the log, once per island, so also
// for a monitor turned on later:
//   isla: DP-4 240 Hz, animations 240 fps, frames 240 fps
// Animations count every tick of Qt's animation clock (shared by all the
// islands, so more than one monitor's rate), frames this island's own. A
// warning instead means the island moves slower than its monitor.
Item {
    id: check

    required property string screenName

    property real hz: 0
    property int frames: 0

    function report(seconds, ticks) {
        const fps = Math.round(ticks / seconds);
        const own = Math.round(check.frames / seconds);
        // i18n: not text
        const line = `${check.screenName} ${Math.round(check.hz)} Hz, animations ${fps} fps, frames ${own} fps`;
        if (Math.min(fps, own) < 0.9 * check.hz)
            // i18n: not text
            console.warn(`isla: ${line}: slower than the monitor, see docs/qt.md`);
        else
            // i18n: not text
            console.info(`isla: ${line}`);
    }

    // The monitor's refresh rate, from the compositor.
    Process {
        running: true
        command: ["hyprctl", "-j", "monitors"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const monitor = JSON.parse(text).find(m => m.name === check.screenName);
                    check.hz = monitor ? monitor.refreshRate : 0;
                } catch (e) {
                    // i18n: not text
                    console.warn("isla: no refresh rate for", check.screenName, e);
                }
            }
        }
    }

    // Startup settles first (the views load, the web apps start).
    Timer {
        interval: 3000
        running: check.hz > 0
        onTriggered: {
            check.frames = 0;
            sampler.start();
            span.start();
        }
    }

    // Counts this island's frames only while sampling.
    Connections {
        target: check.Window.window
        enabled: sampler.running

        function onFrameSwapped() {
            check.frames++;
        }
    }

    // One second of animation: the clock counts its ticks with no script
    // per tick, read once at the end.
    FrameAnimation {
        id: sampler
    }

    Timer {
        id: span

        interval: 1000
        onTriggered: {
            const seconds = sampler.elapsedTime;
            const ticks = sampler.currentFrame;
            sampler.stop();
            check.report(seconds, ticks);
        }
    }
}
