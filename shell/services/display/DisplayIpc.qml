// The display's IPC targets: `isla-night` (night light) and `isla-display` (brightness keys over DDC/CI, turning the monitors off).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.services.state
import qs.services.system
import "night/status-line.js" as Status

// `qs -c isla ipc call isla-night toggle|on|off|warmth <K>` and
// `qs -c isla ipc call isla-display up|down|set <percent>|monitorsOff`.
// up, down and set act on the focused monitor and show the brightness OSD
// there; Ddc debounces the writes behind them, so a held key writes once
// it settles.
Scope {
    id: root

    function focused() {
        const f = Hyprland.focusedMonitor;
        return Ddc.monitor(f ? f.name : IslaState.primaryScreen);
    }

    // Keys pressed before the monitors are known (the first need loads
    // or detects them) wait for them, in order.
    property var waiting: []

    function change(apply) {
        const m = focused();
        if (!Ddc.ready) {
            waiting = waiting.concat([apply]);
            return;
        }
        if (!m || !m.answers)
            return;
        apply(m);
        Osd.showOn("brightness", m.name);
    }

    Connections {
        target: Ddc

        function onReadyChanged() {
            const all = root.waiting;
            root.waiting = [];
            if (Ddc.ready)
                all.forEach(apply => root.change(apply));
        }
    }

    IpcHandler {
        target: "isla-night"

        function toggle(): void {
            NightLight.toggle();
        }
        function on(): void {
            NightLight.setOn(true);
        }
        function off(): void {
            NightLight.setOn(false);
        }
        function warmth(kelvin: int): void {
            NightLight.setWarmth(kelvin);
        }
        // For scripts and tests: "On until 06:12; warmth 3400 K; screen
        // 3400 K" (the screen's temperature eases behind the state). English in
        // any language.
        function status(): string {
            return Status.state(NightLight) + "; warmth " + NightLight.warmth + " K; screen " + NightLight.kelvin + " K"; // i18n: not text
        }
    }

    IpcHandler {
        target: "isla-display"

        function up(): void {
            root.change(m => m.step(1));
        }
        function down(): void {
            root.change(m => m.step(-1));
        }
        function set(percent: int): void {
            root.change(m => m.set(percent));
        }
        function monitorsOff(): void {
            Screens.monitorsOff();
        }
    }
}
