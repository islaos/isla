// What a temporary glance does when the pager pages away from it: kept in Pending, dropped, or left under the arrival that stacked on it.
import QtQuick

// The pager settled on a new glance (Deck.changed). An arrival is
// announced by its content, not its place in the carousel. A temp paged
// away from leaves once the pager rests: an action can commit the glance
// ahead mid-slide (Deck.resolve), and dropping it then would pull its
// page out from under the slide.
QtObject {
    id: paging

    required property var temps
    // Temps the pager left mid-slide ({ entry, stacked }), handled at rest.
    property var away: []

    function paged(to, from) {
        const t = temps;
        const stacked = t.arriving !== "" && to !== null && to.key === t.arriving;
        t.arriving = "";
        if (stacked && to.spoken)
            t.deck.say(to.spoken);
        if (from && from.kind === "temp")
            away = away.concat([
                {
                    entry: from,
                    stacked: stacked
                }
            ]);
        rest();
    }

    // The pager rested, with no drag or scrub on (their snaps stop the
    // spring without a rest): the temps it slid away from leave, unless it
    // is back on one.
    function rest() {
        const d = temps.deck;
        if (d.pos.moving || d.gesture || away.length === 0)
            return;
        const was = away;
        away = [];
        const at = d.entryAt(Math.round(d.pos.target));
        for (const a of was)
            if (!at || at.key !== a.entry.key)
                leftBehind(a.entry, a.stacked);
    }

    function leftBehind(from, stacked) {
        const t = temps;
        if (!t.has(from.key))
            return;
        if (t.leaving[from.key])
            t.drop(from.key, t.leaving[from.key]);
        else if (stacked)
            return;
        else if (from.id === "notification")
            t.keep(from.key);
        else if (from.id === "peek")
            t.drop(from.key, "away");
    }

    property Connections pagerHook: Connections {
        target: paging.temps.deck

        function onChanged(entry, from) {
            paging.paged(entry, from);
        }

        // After the release's own go() (PillInput.settleDrag), and for a
        // release that never starts the spring.
        function onGestureChanged() {
            if (!paging.temps.deck.gesture)
                Qt.callLater(paging.rest);
        }
    }

    property Connections restHook: Connections {
        target: paging.temps.deck.pos

        function onMovingChanged() {
            paging.rest();
        }
    }
}
