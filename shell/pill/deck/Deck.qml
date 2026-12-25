pragma ComponentBehavior: Bound

// One island's state machine: the glance carousel, its position springs, the open view and the rest return.
import QtQuick
import qs.glances
import qs.glances.kit
import qs.services.island
import qs.services.state
import qs.ui
import qs.pill.deck.nav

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

    // Navigation (nav/DeckNav) and the open view (nav/DeckOpen), forwarded.
    readonly property DeckNav nav: DeckNav {
        deck: deck
    }
    readonly property DeckOpen opener: DeckOpen {
        deck: deck
    }
    readonly property var pos: nav.pos
    readonly property var awake: nav.awake
    readonly property int jumpDuration: nav.jumpDuration

    function go(i, velocity) {
        nav.go(i, velocity);
    }
    function step(dir) {
        nav.go(Math.round(pos.target) + dir);
    }
    function scrub(p) {
        nav.scrub(p);
    }
    function jump(i, ms) {
        nav.jump(i, ms);
    }
    function jumpTo(key, ms) {
        const i = indexOf(key);
        if (i >= 0)
            nav.jump(i, ms);
    }
    function settle(at) {
        nav.settle(at);
    }
    function follow(key) {
        nav.follow(key);
    }
    function resolve() {
        nav.resolve();
    }
    function activate(how) {
        opener.activate(how);
    }
    function open(entry) {
        opener.open(entry);
    }
    function openScreen(view, entry) {
        opener.openScreen(view, entry);
    }
    function prepareOpen() {
        opener.prepareOpen();
    }
    function close(how) {
        opener.close(how);
    }
    function dismissLayer() {
        return opener.dismissLayer();
    }
    function pressEscape() {
        opener.pressEscape();
    }
    function say(text) {
        opener.say(text);
    }
    function closeForApp() {
        opener.closeForApp();
    }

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

    function start() {
        carousel.started = true;
        home.place();
    }

    Component.onCompleted: {
        Decks.register(screenName, deck);
        Qt.callLater(start);
    }
    Component.onDestruction: Decks.unregister(screenName, deck)

    // Later, not inside the change: closing the view while ActivityStage
    // picks the current activity would make a binding loop.
    onAppOpenChanged: Qt.callLater(closeForApp)
}
