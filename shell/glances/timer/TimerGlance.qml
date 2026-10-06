// The Timer glance: the shared timer in the pill (idle, counting, ringing), its bubble, the Timer card and its actions.
import QtQuick
import qs.glances.kit
import qs.services.island
import "actions.js" as Actions

// One TimerService for every monitor. The idle return never fires on it
// while it counts or rings (SPEC 3.1).
GlanceDef {
    name: "timer"
    label: "Timer"
    glyph: String.fromCodePoint(0xF13AB)
    busyGuard: TimerService.state === "running" || TimerService.state === "done"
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

    function menuHead(entry) {
        return Actions.head(TimerService);
    }

    function actions(entry) {
        return Actions.rows(TimerService);
    }
}
