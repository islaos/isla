// The temporary glances' dwell counts: settled when a count starts or pauses, with one Timer for the first to run out, never per frame.
import QtQuick

// A count runs for every temp with a dwell that is not leaving, except
// the one on screen while it is hovered, dragged or lifted, and none while
// a view is open. Rows read `left` and `msLeft` when `clock` moves and
// drain their ring themselves (LifeRing).
QtObject {
    id: counts

    required property var temps

    // ms each key had counted at the last settle, and a counter rows sync
    // their ring to (it moves whenever a count starts, pauses or restarts).
    property var elapsed: ({})
    property int clock: 0
    // The keys counting since `stamp` (ms, Date.now()).
    property var runningKeys: []
    property real stamp: 0

    // The keys counting now, one per line. Changes only when a count
    // starts or pauses.
    readonly property string counting: {
        const deck = temps.deck;
        if (deck.openView !== "")
            return "";
        const paused = deck.hovered || deck.gesture || temps.lift !== 0 ? deck.currentKey : "";
        return temps.list.filter(e => temps.dwellOf(e) > 0 && !temps.leaving[e.key] && e.key !== paused).map(e => e.key).join("\n");
    }
    onCountingChanged: settle()

    // Fraction of the dwell left at the last settle (the ring's start), 1
    // for one that never runs out.
    function left(key) {
        const e = temps.entry(key);
        const ms = e ? temps.dwellOf(e) : 0;
        return ms > 0 ? Math.max(0, 1 - (elapsed[key] ?? 0) / ms) : 1;
    }

    // ms until `key` runs out from the last settle while it counts, else 0
    // (the ring holds still).
    function msLeft(key) {
        if (!runningKeys.includes(key))
            return 0;
        const e = temps.entry(key);
        return e ? Math.max(0, temps.dwellOf(e) - (elapsed[key] ?? 0)) : 0;
    }

    // Adds the time since the last settle to every key that counted, takes
    // the new set of counting keys, and arms the expiry for the first of
    // them to run out.
    function settle() {
        const now = Date.now();
        for (const key of runningKeys)
            if (temps.has(key))
                elapsed[key] = (elapsed[key] ?? 0) + now - stamp;
        stamp = now;
        runningKeys = counting === "" ? [] : counting.split("\n");
        clock++;
        arm();
    }

    function arm() {
        let next = Infinity;
        for (const key of runningKeys)
            next = Math.min(next, msLeft(key));
        expiry.stop();
        if (next < Infinity) {
            expiry.interval = Math.ceil(next);
            expiry.start();
        }
    }

    // `key`'s count starts again from 0.
    function restart(key) {
        settle();
        elapsed[key] = 0;
        clock++;
        arm();
    }

    function forget(key) {
        delete elapsed[key];
    }

    function reset() {
        elapsed = {};
    }

    // The first running count reaching its dwell.
    readonly property Timer expiry: Timer {
        onTriggered: {
            counts.settle();
            for (const key of counts.runningKeys.slice()) {
                const e = counts.temps.entry(key);
                if (e && !counts.temps.leaving[key] && (counts.elapsed[key] ?? 0) >= counts.temps.dwellOf(e))
                    counts.temps.expire(key);
            }
        }
    }
}
