// The deck's temporary glances: notifications, the track peek, a ringing call and a finished timer.
import QtQuick
import qs.services.island
import qs.services.state
import qs.services.system

// SPEC 2.4 and 3: temporary entries { key, id, kind: "temp", data, after,
// dwell, spoken } join the carousel right after the glance on screen when
// they arrived (`after`; a second one arriving on a temp inherits its
// origin, so it lands after the first) and the pager slides to them with
// its own spring, the same motion as a drag. A notification leaves after
// 5 s on its own, a peek after 3 s; a ringing call and a finished timer
// never by time. The count pauses while the pointer is over the island, a
// press holds it, or a view is open. Paged away, a notification goes to
// Pendentes and a peek ends; one that runs out off screen goes to
// Pendentes too. A flick up (or Super+Alt+Up) dismisses it: it rises 18 px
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
    // ms each key has counted, and a counter rows bind their ring to.
    property var elapsed: ({})
    property int clock: 0
    // The arrival the pager is sliding to: reaching it keeps the temp it
    // left (a stack), instead of sending it to Pendentes.
    property string arriving: ""
    readonly property bool passive: !deck.busy && !deck.gesture
    readonly property var dwells: ({
            notification: 5000,
            peek: 3000
        })

    function has(key) {
        return list.some(e => e.key === key);
    }

    function entry(key) {
        return list.find(e => e.key === key) ?? null;
    }

    function dwellOf(e) {
        return e.dwell ?? dwells[e.id] ?? 0;
    }

    // Fraction of the dwell left (the ring), 1 for one that never runs out.
    function left(key) {
        const e = entry(key);
        const ms = clock >= 0 && e ? dwellOf(e) : 0;
        return ms > 0 ? Math.max(0, 1 - (elapsed[key] ?? 0) / ms) : 1;
    }

    // An arrival on this deck: a temporary glance while the island is
    // passive (true), else the `ear` beside it when given (SPEC 2.5).
    function announce(e, ear) {
        if (passive) {
            arrive(e);
            return true;
        }
        if (ear)
            deck.bubbles.ear(ear);
        return false;
    }

    // Inserts `e` after the glance on screen and pages to it. One already
    // there starts its count again.
    function arrive(e) {
        elapsed[e.key] = 0;
        clock++;
        if (has(e.key))
            return;
        const cur = deck.current;
        e.after = cur ? (cur.kind === "temp" ? cur.after : cur.key) : "home";
        arriving = e.key;
        list = list.concat([e]);
        const i = deck.indexOf(e.key);
        local();
        if (Math.abs(i - deck.pos.value) > 1.5)
            deck.jump(i);
        else
            deck.go(i);
        deck.say(e.spoken || deck.labelOf(e));
    }

    // Flick up, Super+Alt+Up, Marcar como lida: gone, not kept.
    function dismiss(key) {
        lift = 0;
        if (has(key))
            leave(key, "dismiss");
    }

    // Every temp out at once, without motion or Pendentes (dev reset).
    function clear() {
        lift = 0;
        arriving = "";
        leaving = {};
        elapsed = {};
        list = [];
    }

    // Paged away or run out off screen: a notification is kept in
    // Pendentes (a transient one, which asks not to be kept, expires).
    function keep(key) {
        const e = entry(key);
        const n = e && e.data ? e.data.n : null;
        if (n && n.transient)
            drop(key, "expired");
        else if (n) {
            Pending.add(n);
            drop(key, "keep");
            deck.say("Guardada em Pendentes, " + Pending.count);
        } else
            drop(key, "away");
    }

    // The sender closed it, or it was handled elsewhere: off screen it
    // just leaves; on screen the pager goes back to its origin first.
    function gone(key) {
        if (!has(key))
            return;
        if (deck.currentKey === key && deck.openView === "")
            leave(key, "gone");
        else
            drop(key, "gone");
    }

    // A click: opens `view` ("glance" opens `target`'s card, else a screen
    // with `target` as its entry) and parks the pager on the origin under
    // it, so closing lands back there.
    function open(key, view, target) {
        if (!has(key))
            return;
        mark(key, "open");
        const origin = originOf(key);
        if (view === "glance")
            deck.open(target);
        else
            deck.openScreen(view, target);
        if (deck.currentKey === key) {
            local();
            deck.jumpTo(origin, 1);
        } else
            drop(key, "open");
    }

    // Temps are this monitor's own: their moves are never mirrored to the
    // other islands under sync (Deck.localMove, when the deck has it).
    function local() {
        if ("localMove" in deck)
            deck.localMove = true;
    }

    function originOf(key) {
        const e = entry(key);
        if (e && deck.indexOf(e.after) >= 0)
            return e.after;
        const rest = deck.home.restTarget();
        return rest ? rest.key : "home";
    }

    function mark(key, how) {
        leaving = Object.assign({}, leaving, {
            [key]: how
        });
    }

    // Back to the origin with the pager spring, then out of the carousel
    // once the pager settles there (onChanged).
    function leave(key, how) {
        if (leaving[key])
            return;
        mark(key, how);
        if (deck.currentKey !== key) {
            drop(key, how);
            return;
        }
        deck.say(how === "dismiss" ? "Dispensada" : "Saiu");
        local();
        deck.go(deck.indexOf(originOf(key)));
    }

    function drop(key, how) {
        const e = entry(key);
        if (!e)
            return;
        const next = Object.assign({}, leaving);
        delete next[key];
        leaving = next;
        delete elapsed[key];
        list = list.filter(x => x.key !== key);
        const n = e.data ? e.data.n : null;
        if (n && n.transient && n.tracked && how !== "keep" && how !== "open")
            n.expire();
    }

    function expire(key) {
        const e = entry(key);
        if (deck.currentKey === key)
            leave(key, "timeout");
        else if (e.id === "notification")
            keep(key);
        else
            drop(key, "timeout");
    }

    // One frame of every running count.
    function tick(ms) {
        const held = deck.openView !== "";
        for (const e of list.slice()) {
            const total = dwellOf(e);
            if (held || total <= 0 || leaving[e.key])
                continue;
            if (deck.currentKey === e.key && (deck.hovered || deck.gesture || lift !== 0))
                continue;
            elapsed[e.key] = (elapsed[e.key] ?? 0) + ms;
            if (elapsed[e.key] >= total)
                expire(e.key);
        }
        clock++;
    }

    // The pager settled on a new glance. An arrival is announced by its
    // content, not its place in the carousel.
    function paged(to, from) {
        const stacked = arriving !== "" && to !== null && to.key === arriving;
        arriving = "";
        if (stacked && to.spoken)
            deck.say(to.spoken);
        if (!from || from.kind !== "temp" || !has(from.key))
            return;
        if (leaving[from.key])
            drop(from.key, leaving[from.key]);
        else if (stacked)
            return;
        else if (from.id === "notification")
            keep(from.key);
        else if (from.id === "peek")
            drop(from.key, "away");
    }

    // The track changed: a 3 s peek (unless the setting is off). `data`
    // ({ title, artist, art }) stands in for Media (dev fakes).
    function peek(data) {
        if (!IslaState.trackPeek || !passive || (!data && !Media.active))
            return;
        arrive({
            key: "peek",
            id: "peek",
            kind: "temp",
            data: data ?? null,
            spoken: "Tocando " + (data ? data.title : Media.title)
        });
    }

    // The timer reached zero: announced on the focused island unless the
    // timer glance is on screen there or out in a bubble anywhere.
    function timerDone() {
        if (Decks.focused() !== deck || deck.currentKey === "timer")
            return;
        if (Decks.all.some(d => d.bubbles.names.includes("timer")))
            return;
        announce({
            key: "timerdone",
            id: "timerdone",
            kind: "temp",
            data: null,
            spoken: "Timer terminou"
        }, {
            key: "timerdone",
            glyph: Theme.glyph.bell,
            icon: "",
            title: "Timer",
            open: () => deck.open({
                    key: "timer",
                    id: "timer",
                    kind: "glance",
                    data: null
                })
        });
    }

    property Connections pagerHook: Connections {
        target: temps.deck

        function onChanged(entry, from) {
            temps.paged(entry, from);
        }
    }

    property Connections mediaHook: Connections {
        target: Media

        function onAnnounce() {
            if (Osd.armed && Decks.focused() === temps.deck)
                temps.peek(null);
        }
    }

    property FrameAnimation ticker: FrameAnimation {
        running: temps.list.some(e => temps.dwellOf(e) > 0)
        onTriggered: temps.tick(frameTime * 1000)
    }

    // TimerService (the timer slice) may be missing from this checkout:
    // its signals are hooked by name, with no target when it is absent, so
    // the deck loads either way.
    Component.onCompleted: {
        const hook = Qt.createQmlObject("import QtQuick; import qs.services.island; Connections { property var sink; ignoreUnknownSignals: true; target: typeof TimerService === 'undefined' ? null : TimerService; function onFinished() { sink.timerDone(); } function onStateChanged() { if (target.state !== 'done') sink.gone('timerdone'); } }", temps, "TimerHook");
        hook.sink = temps;
    }
}
