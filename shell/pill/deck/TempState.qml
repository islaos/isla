// The deck's temporary glances: notifications, the track peek, a ringing call and a finished timer.
import QtQuick
import qs.pill.deck.temps

// SPEC 2.4 and 3: temporary entries { key, id, kind: "temp", data, after,
// dwell, spoken } join the carousel right after the glance on screen when
// they arrived (`after`; a second one arriving on a temp inherits its
// origin, so it lands after the first) and the pager slides to them with
// its own spring, the same motion as a drag. A notification leaves after
// 5 s on its own, a peek after 3 s; a ringing call and a finished timer
// never by time. The count pauses while the pointer is over the island, a
// press holds it, or a view is open. Paged away, a notification goes to
// Pending and a peek ends; one that runs out off screen goes to
// Pending too. A flick up (or Super+Alt+Up) dismisses it: it rises 18 px
// and fades while the pager springs back to its origin.
QtObject {
    id: temps

    required property var deck

    property var list: []
    // The temp on screen follows a held up-drag by this much (px, <= 0);
    // the pager input sets it, the rows draw it.
    property real lift: 0
    // Keys on their way out, and how: "dismiss", "timeout", "open", ...
    property var leaving: ({})
    // The arrival the pager is sliding to: reaching it keeps the temp it
    // left (a stack), instead of sending it to Pending.
    property string arriving: ""
    readonly property bool passive: !deck.busy && !deck.gesture
    readonly property var dwells: ({
            notification: 5000,
            peek: 3000
        })

    // Keeping or dropping the temps the pager pages away from.
    readonly property TempPaging paging: TempPaging {
        temps: temps
    }

    // The dwell counts, settled when one starts or pauses (rows read them).
    readonly property TempCounts counts: TempCounts {
        temps: temps
    }

    // How temps arrive (announce, arrive, peek, timerDone) and leave
    // (keep, gone, open, drop, expire).
    readonly property TempArrivals arrivals: TempArrivals {
        temps: temps
    }
    readonly property TempExit exits: TempExit {
        temps: temps
    }

    function has(key) {
        return list.some(e => e.key === key);
    }

    function entry(key) {
        return list.find(e => e.key === key) ?? null;
    }

    function dwellOf(e) {
        return e.dwell ?? dwells[e.id] ?? 0;
    }

    // Flick up, Super+Alt+Up, Mark as read: gone, not kept.
    function dismiss(key) {
        lift = 0;
        if (has(key))
            exits.leave(key, "dismiss");
    }

    // Every temp out at once, without motion or Pending (dev reset).
    function clear() {
        lift = 0;
        arriving = "";
        leaving = {};
        counts.reset();
        list = [];
        paging.away = [];
    }

    // Temps are this monitor's own: their moves are never mirrored to the
    // other islands under sync (Deck.localMove, when the deck has it).
    function local() {
        if ("localMove" in deck)
            deck.localMove = true;
    }

    // Flows of the parts, under the names the glances and services call.
    readonly property var announce: arrivals.announce
    readonly property var arrive: arrivals.arrive
    readonly property var peek: arrivals.peek
    readonly property var timerDone: arrivals.timerDone
    readonly property var keep: exits.keep
    readonly property var gone: exits.gone
    readonly property var open: exits.open
    readonly property var drop: exits.drop
    readonly property var expire: exits.expire
}
