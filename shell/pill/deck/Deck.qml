pragma ComponentBehavior: Bound

// One island's state machine: the glance carousel, its position springs, the open view and the rest return.
import QtQuick
import qs.glances
import qs.glances.kit
import qs.services.island
import qs.services.state
import qs.ui
import qs.ui.wave

// Per monitor (gestures SPEC 2): the carousel `entries` ({ key, id, kind,
// data }), the pager position `pos` (a fractional index), Home's
// `awake` and `upper` layer, and the open view. Sub-objects own the rest:
// `carousel` (composing the entries), `home` (Home's forms, rest, pin),
// `idle` (rest return, hover expansion, workspace flash), `bubbles`,
// `temps` (temporary glances), `menu` (quick actions) and `edit`.
Item {
    id: deck

    required property string screenName
    property var monitor: null
    // The window's IslaShape, for traces.
    property Item shape: null

    property var entries: []
    property int index: 0
    readonly property var current: entries.length > 0 ? entries[Math.min(index, entries.length - 1)] : null
    readonly property string currentKey: current ? current.key : ""
    readonly property int count: entries.length

    // "expanded" or "flash": which upper layer Home wakes into.
    property string upper: "expanded"
    // A far jump's crossfade is running (idle return, Super+Alt+N).
    property bool jumping: false
    readonly property int jumpDuration: jumpEnd.interval
    readonly property bool moving: pos.moving || awake.moving || jumping
    // The next settle is the island's own (an idle return, a workspace
    // flash, a pin, a synced follow): the other monitors do not mirror it.
    property bool localMove: false

    // The open view: "" (none), "glance" (openEntry's card), "panel",
    // "notifications", "control" (the Control center, its page through
    // ControlCenter) or "notification" (a banner).
    property string openView: ""
    property var openEntry: null
    readonly property string openKey: openEntry ? openEntry.key : ""
    // The open view came from the panel (Home's hub) or another view
    // through hub.run (the Control center): its own close, Esc, a push
    // and Super+Alt+Up go back there (hub.back).
    property bool fromPanel: false
    // This island's panel view (ExpandedView), for the dev hooks.
    property Item panel: null
    // The pill's wheel (PillWheel): resolve() settles its pending scrub.
    property var wheel: null
    // An app view, the launcher or the share picker is up (the window).
    property bool appOpen: false
    // SPEC 2.5: a view, an app, a bubble card, edit mode or the menu.
    readonly property bool busy: openView !== "" || appOpen || bubbles.cardKey !== "" || edit.on || menu.open
    // The menu card, an open bubble card or edit mode holds the keyboard.
    readonly property bool wantsKeyboard: menu.open || bubbles.cardKey !== "" || edit.on

    // The pointer is over the pill, a bubble or ear, or the menu card; a
    // press or drag is on.
    property bool pillHovered: false
    readonly property bool hovered: pillHovered || bubbles.hovered || menu.hovered
    property bool gesture: false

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

    readonly property DeckHome home: DeckHome {
        deck: deck
    }
    readonly property DeckIdle idle: DeckIdle {
        deck: deck
    }
    readonly property BubbleState bubbles: BubbleState {
        deck: deck
    }
    readonly property TempState temps: TempState {
        deck: deck
    }
    readonly property MenuState menu: MenuState {
        deck: deck
    }
    readonly property EditState edit: EditState {
        deck: deck
    }
    readonly property DeckCarousel carousel: DeckCarousel {
        deck: deck
    }
    readonly property DeckPanel hub: DeckPanel {
        deck: deck
    }

    // The text the screen reader announces (a polite live region).
    property string announcement: ""

    signal changed(var entry, var from)
    // A far jump to index `target` is about to snap the position: the
    // window starts the pill's morph first, so it springs instead of
    // following the snap (PillMotion.prepareJump).
    signal jumpStarting(int target)
    signal opened(string view)
    signal closed(string view)
    // Every say(), repeats included (the announcer speaks each one).
    signal spoke(string text)

    function entryAt(i) {
        return i >= 0 && i < entries.length ? entries[i] : null;
    }

    function indexOf(key) {
        return entries.findIndex(e => e.key === key);
    }

    function defOf(entry) {
        return entry ? Glances.def(entry.id) : null;
    }

    function labelOf(entry) {
        const d = defOf(entry);
        return d ? d.label : "";
    }

    function clampIndex(i) {
        return Math.max(0, Math.min(entries.length - 1, i));
    }

    // Pages to `i` with the pager spring (0.36 / 0.8), optionally flung
    // with `velocity` (glances per second). Reduced motion crossfades.
    function go(i, velocity) {
        i = clampIndex(i);
        if (Theme.reducedMotion && !gesture && Math.round(pos.value) !== i)
            return jump(i, 140);
        if (velocity !== undefined)
            pos.velocity = velocity;
        pos.target = i;
        if (!pos.moving)
            settle();
        menu.hide();
    }

    function step(dir) {
        go(Math.round(pos.target) + dir);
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
        i = clampIndex(i);
        jumpStarting(i);
        awake.snap();
        pos.target = i;
        pos.snap();
        jumping = true;
        jumpEnd.interval = ms || (Theme.reducedMotion ? 140 : 300);
        jumpEnd.restart();
        settle();
    }

    function jumpTo(key, ms) {
        const i = indexOf(key);
        if (i >= 0)
            jump(i, ms);
    }

    // The position came to rest (or resolve() committed its target `at`):
    // a new current glance is announced and, with IslaState.sync "sync",
    // mirrored on the other monitors. Once per glance: the rest after an
    // early commit finds it current already.
    function settle(at) {
        const i = clampIndex(at ?? Math.round(pos.value));
        if (i === index || i < 0)
            return;
        const from = current;
        const local = localMove;
        localMove = false;
        index = i;
        say(labelOf(current) + ", " + (index + 1) + " of " + entries.length);
        changed(current, from);
        if (!local && IslaState.sync === "sync")
            for (const other of Decks.all)
                if (other !== deck)
                    other.follow(currentKey);
    }

    // Sync: another monitor settled on `key`. Skipped when the glance is
    // not in this carousel (bubbled, Home only) or a view, a layer or a
    // gesture is up here; opening is never synced.
    function follow(key) {
        const i = indexOf(key);
        if (i < 0 || i === index || busy || gesture)
            return;
        localMove = true;
        go(i);
    }

    // An action on the glance on screen, taken while the pill pages, acts
    // on the glance it is heading to: a pending wheel scrub settles now,
    // and the pager's target becomes current while the spring finishes. A
    // sideways drag's fractional target is no glance yet: left alone.
    function resolve() {
        if (wheel)
            wheel.resolve();
        if (Number.isInteger(pos.target))
            settle(pos.target);
    }

    // Click or Enter on the current glance; `how` is "click" or "key".
    function activate(how) {
        if (openView !== "")
            return;
        resolve();
        const e = current;
        if (!e)
            return;
        menu.hide();
        const d = defOf(e);
        if (d && d.activate(deck, e, how))
            return;
        if (d && d.card)
            open(e);
    }

    // Opens `entry`'s card on the island; opened inside hub.run (from the
    // panel), closing it goes back to the panel.
    function open(entry) {
        prepareOpen();
        fromPanel = hub.opening;
        openEntry = entry;
        openView = "glance";
        say(labelOf(entry) + ", open");
        opened("glance");
    }

    // Opens a view that is not a glance card: "panel", "notifications",
    // "control" or "notification".
    function openScreen(view, entry) {
        prepareOpen();
        openEntry = entry ?? current;
        fromPanel = view !== "panel" && hub.opening;
        openView = view;
        say((view === "panel" ? "Panel" : labelOf(openEntry)) + ", open");
        opened(view);
    }

    function prepareOpen() {
        menu.hide();
        if (edit.on)
            edit.exit(true);
        if (bubbles.cardKey !== "")
            bubbles.closeCard();
    }

    // Back to the same glance with the shrinking pairs. A view opened from
    // the panel or the Control center goes back there on its own close,
    // Esc, a push or the key; a click outside, an app opening or the view's
    // source going away close the island as before.
    function close(how) {
        if (openView === "")
            return;
        if (fromPanel && ["card", "esc", "push", "key"].includes(how)) {
            hub.back();
            return;
        }
        const was = openView;
        openView = "";
        openEntry = null;
        fromPanel = false;
        say("Closed, " + labelOf(current));
        closed(was);
    }

    // A click outside the island closes the deck's layer on top (the menu
    // card, a bubble card, edit mode, applying it); false when none is up.
    function dismissLayer() {
        if (menu.open)
            menu.hide();
        else if (bubbles.cardKey !== "")
            bubbles.closeCard();
        else if (edit.on)
            edit.exit(true);
        else
            return false;
        return true;
    }

    // Esc: the deck's top layer, else the open view.
    function pressEscape() {
        if (!dismissLayer())
            close("esc");
    }

    function say(text) {
        announcement = text;
        spoke(text);
    }

    // Later, not inside the change: the window's current activity decides
    // appOpen, and closing the view now would change what it is choosing
    // from while it chooses (a binding loop on ActivityStage.current).
    onAppOpenChanged: Qt.callLater(closeForApp)
    function closeForApp() {
        if (appOpen)
            close("app");
    }
    function start() {
        carousel.started = true;
        home.place();
    }

    Component.onCompleted: {
        Decks.register(screenName, deck);
        Qt.callLater(start);
    }
    Component.onDestruction: Decks.unregister(screenName, deck)

    Connections {
        target: deck.pos

        function onMovingChanged() {
            if (!deck.pos.moving && !deck.gesture)
                deck.settle();
        }
    }

    Timer {
        id: jumpEnd

        onTriggered: deck.jumping = false
    }
}
