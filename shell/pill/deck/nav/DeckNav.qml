// The deck's paging: the position springs, pages and far jumps, the settle and the monitor sync.
import QtQuick
import qs.services.island
import qs.services.state
import qs.ui.wave

// Everything that moves the carousel's position; the Deck forwards its
// public functions here and reads `pos`, `awake` and `jumpDuration` back.
Item {
    id: nav

    required property var deck

    readonly property int jumpDuration: jumpEnd.interval
    // Stepped by this island's frames alone (Waves.windowSpring).
    readonly property var pos: islandSpring(0.36, 0.8, 0.0005)
    // 0 Home at rest, 1 its upper layer.
    readonly property var awake: islandSpring(0.44, 0.74, 0.002)

    function islandSpring(response, damping, epsilon) {
        return Waves.windowSpring(deck, {
            response: response,
            dampingFraction: damping,
            epsilon: epsilon,
            window: Qt.binding(() => deck.Window.window)
        });
    }

    // Pages to `i` with the pager spring (0.36 / 0.8), optionally flung
    // with `velocity` (glances per second). Reduced motion crossfades.
    function go(i, velocity) {
        i = deck.clampIndex(i);
        if (Theme.reducedMotion && !deck.gesture && Math.round(pos.value) !== i)
            return jump(i, 140);
        if (velocity !== undefined)
            pos.velocity = velocity;
        pos.target = i;
        if (!pos.moving)
            settle();
        deck.menu.hide();
    }

    // Drag: the position follows the finger, no spring.
    function scrub(p) {
        pos.target = p;
        pos.snap();
    }

    // A far jump (idle return, middle click, Super+Alt+N): no slide
    // through the glances between; the content crossfades in `ms` (300,
    // 140 reduced) while the pill springs to the new size.
    function jump(i, ms) {
        i = deck.clampIndex(i);
        deck.jumpStarting(i);
        awake.snap();
        pos.target = i;
        pos.snap();
        deck.jumping = true;
        jumpEnd.interval = ms || (Theme.reducedMotion ? 140 : 300);
        jumpEnd.restart();
        settle();
    }

    // The position came to rest (or resolve() committed its target `at`):
    // a new current glance is announced and, with IslaState.sync "sync",
    // mirrored on the other monitors. Once per glance: the rest after an
    // early commit finds it current already.
    function settle(at) {
        const i = deck.clampIndex(at ?? Math.round(pos.value));
        if (i === deck.index || i < 0)
            return;
        const from = deck.current;
        const local = deck.localMove;
        deck.localMove = false;
        deck.index = i;
        deck.say(qsTrId("pill.deckNav.of").arg(deck.labelOf(deck.current)).arg(deck.index + 1).arg(deck.entries.length));
        deck.changed(deck.current, from);
        if (!local && IslaState.sync === "sync")
            Decks.all.filter(other => other !== deck).forEach(other => other.follow(deck.currentKey));
    }

    // Sync: another monitor settled on `key`. Skipped when the glance is
    // not in this carousel (bubbled, Home only) or a view, a layer or a
    // gesture is up here; opening is never synced.
    function follow(key) {
        const i = deck.indexOf(key);
        if (i < 0 || i === deck.index || deck.busy || deck.gesture)
            return;
        deck.localMove = true;
        go(i);
    }

    // An action on the glance on screen, taken while the pill pages, acts
    // on the glance it is heading to: a pending wheel scrub settles now,
    // and the pager's target becomes current while the spring finishes. A
    // sideways drag's fractional target is no glance yet: left alone.
    function resolve() {
        if (deck.wheel)
            deck.wheel.resolve();
        if (Number.isInteger(pos.target))
            settle(pos.target);
    }

    Connections {
        target: nav.pos

        function onMovingChanged() {
            if (!nav.pos.moving && !nav.deck.gesture)
                nav.settle();
        }
    }

    Timer {
        id: jumpEnd

        onTriggered: nav.deck.jumping = false
    }
}
