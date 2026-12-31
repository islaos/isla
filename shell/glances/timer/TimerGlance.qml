// The Timer glance: the shared timer in the pill (idle, counting, ringing), its bubble, the Timer card and its actions.
import QtQuick
import qs.glances.kit
import qs.services.island
import "actions.js" as Actions

// One TimerService for every monitor. Live while it counts or is paused
// (at the front of the carousel and the rest target); the idle return never fires on it while it counts or rings
// (SPEC 3.1).
GlanceDef {
    name: "timer" // i18n: not text
    label: qsTrId("glances.timerGlance.timer")
    glyph: String.fromCodePoint(0xF13AB)
    busyGuard: TimerService.state === "running" || TimerService.state === "done"
    liveRank: TimerService.state === "running" || TimerService.state === "paused" ? 10 : 0
    // The bubble pulses while it rings (read by the bubbles slice).
    readonly property bool alert: TimerService.state === "done"
    row: Component {
        TimerRow {}
    }
    mini: Component {
        TimerMini {}
    }
    card: Component {
        TimerCard {}
    }
    sizes: ["S", "Wide", "Large"] // i18n: not text
    widget: Component {
        TimerWidget {}
    }

    function menuHead(entry) {
        return Actions.head(TimerService);
    }

    function actions(entry) {
        return Actions.rows(TimerService);
    }
}
