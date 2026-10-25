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
    // Fraction of the dwell left at the last settle, 1 when it never runs
    // out, and the ms the ring then takes to empty (0: it holds still).
    // Synced when the deck's counts settle, never per frame: LifeRing
    // drains itself.
    property real remaining: 1
    property int drainMs: 0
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

    function syncRing() {
        remaining = temps ? temps.counts.left(key) : 1;
        drainMs = temps ? Math.round(temps.counts.msLeft(key)) : 0;
    }

    onKeyChanged: syncRing()
    Component.onCompleted: syncRing()

    Connections {
        target: row.temps ? row.temps.counts : null

        function onClockChanged() {
            row.syncRing();
        }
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
