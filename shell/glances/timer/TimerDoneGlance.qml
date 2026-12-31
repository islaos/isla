// The temporary "timer finished" glance: the ringing timer row, pushed in beside another glance until stopped.
import QtQuick
import qs.glances.kit
import qs.services.island
import "actions.js" as Actions

// The notifications slice inserts it as a temp (key "timerdone") on
// TimerService.finished when the Timer glance is not on screen, and drops
// it once the timer leaves "done". Never bubbled, never in edit mode.
GlanceDef {
    name: "timerdone" // i18n: not text
    label: qsTrId("glances.timerDoneGlance.timer")
    glyph: String.fromCodePoint(0xF009E)
    bubbleable: false
    hideable: false
    available: TimerService.state === "done"
    busyGuard: true
    row: Component {
        TimerRow {}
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
