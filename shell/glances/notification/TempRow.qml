// Base of a temporary glance's row: its dwell left for the ring, and the rise and fade of a flick up.
import QtQuick
import qs.glances.kit
import qs.services.state

// 56 tall, radius 26 (SPEC 5; the notification row scales both by
// Theme.notice). While an up-drag holds it the row follows
// deck.temps.lift and fades (1 + lift / 60); dismissed, it rises 18 px and
// fades out as the pager springs back to its origin; let go short of the
// flick, it springs back. Reduced motion fades only.
GlanceRow {
    id: row

    readonly property var temps: deck ? deck.temps : null
    readonly property string key: entry ? entry.key : ""
    // Fraction of the dwell left, 1 when it never runs out.
    readonly property real remaining: temps ? temps.left(key) : 1
    readonly property bool dismissed: temps !== null && temps.leaving[key] === "dismiss"
    readonly property bool held: temps !== null && deck.currentKey === key && temps.lift !== 0
    readonly property real rise: dismissed ? -18 : held ? temps.lift : 0
    property real shownRise: Theme.reducedMotion ? 0 : rise
    property real fade: dismissed ? 0 : 1 + rise / 60

    implicitHeight: 56
    radius: 26
    opacity: fade
    transform: Translate {
        y: row.shownRise
    }

    Behavior on shownRise {
        enabled: !row.held

        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    Behavior on fade {
        enabled: !row.held

        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }
}
