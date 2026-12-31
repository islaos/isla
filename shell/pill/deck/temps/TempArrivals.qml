// How temporary glances arrive: any arrival, the track peek and the finished timer.
import QtQuick
import qs.services.island
import qs.services.state
import qs.services.system

// Part of TempState: the entries join the carousel through `arrive`, and
// the sources that raise them (Media's track change, the timer service)
// are hooked here.
QtObject {
    id: arrivals

    required property var temps

    // An arrival on this deck: a temporary glance while the island is
    // passive (true), else the `ear` beside it when given (SPEC 2.5).
    function announce(e, ear) {
        if (temps.passive) {
            arrive(e);
            return true;
        }
        if (ear)
            temps.deck.bubbles.ear(ear);
        return false;
    }

    // Inserts `e` after the glance on screen and pages to it. One already
    // there starts its count again.
    function arrive(e) {
        const deck = temps.deck;
        temps.counts.restart(e.key);
        if (temps.has(e.key))
            return;
        const cur = deck.current;
        e.after = cur ? (cur.kind === "temp" ? cur.after : cur.key) : "home";
        temps.arriving = e.key;
        temps.list = temps.list.concat([e]);
        const i = deck.indexOf(e.key);
        temps.local();
        if (Math.abs(i - deck.pos.value) > 1.5)
            deck.jump(i);
        else
            deck.go(i);
        deck.say(e.spoken || deck.labelOf(e));
    }

    // The track changed: a 3 s peek (unless it or what plays is off). `data`
    // ({ title, artist, art }) stands in for Media (dev fakes).
    function peek(data) {
        if (!IslaState.trackPeek || !IslaState.showPlaying || !temps.passive || (!data && !Media.active))
            return;
        arrive({
            key: "peek",
            id: "peek",
            kind: "temp",
            data: data ?? null,
            spoken: qsTrId("pill.tempArrivals.playing").arg(data ? data.title : Media.title)
        });
    }

    // The timer reached zero: announced on the focused island unless the
    // timer glance is on screen there or out in a bubble anywhere.
    function timerDone() {
        const deck = temps.deck;
        if (Decks.focused() !== deck || deck.currentKey === "timer")
            return;
        if (Decks.all.some(d => d.bubbles.names.includes("timer")))
            return;
        announce({
            key: "timerdone",
            id: "timerdone",
            kind: "temp",
            data: null,
            spoken: qsTrId("pill.tempArrivals.timerDone")
        }, {
            key: "timerdone",
            glyph: Theme.glyph.bell,
            icon: "",
            title: qsTrId("pill.tempArrivals.timer"),
            open: () => deck.open({
                    key: "timer",
                    id: "timer",
                    kind: "glance",
                    data: null
                })
        });
    }

    // A peek on screen goes when what plays is hidden.
    property Connections privacyHook: Connections {
        target: IslaState

        function onShowPlayingChanged() {
            if (!IslaState.showPlaying)
                arrivals.temps.dismiss("peek");
        }
    }

    property Connections mediaHook: Connections {
        target: Media

        function onAnnounce() {
            if (Osd.armed && Decks.focused() === arrivals.temps.deck)
                arrivals.peek(null);
        }
    }

    // TimerService (the timer slice) may be missing from this checkout:
    // its signals are hooked by name, with no target when it is absent, so
    // the deck loads either way.
    Component.onCompleted: {
        const hook = Qt.createQmlObject("import QtQuick; import qs.services.island; Connections { property var sink; ignoreUnknownSignals: true; target: typeof TimerService === 'undefined' ? null : TimerService; function onFinished() { sink.timerDone(); } function onStateChanged() { if (target.state !== 'done') sink.gone('timerdone'); } }", temps, "TimerHook"); // i18n: not text
        hook.sink = temps;
    }
}
