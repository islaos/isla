pragma Singleton

// The Features map's state (Super+/): open on the focused monitor with an optional search, the row the keys are on, what runs once it has left, and which features are new since the last look.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.modal
import qs.services.state
import "features.js" as Registry

// Super+/ (modules/hyprland.lua, the custom event "isla-guide toggle" on
// Hyprland's socket, so no process starts per press), the panel's tool,
// the launcher's Features result or `isla-guide` open it. Every way out
// drops the overlay's keyboard, as the workspace overview's (Overview):
// Esc, a row run, a click outside, a modal card, a view a bind opens on an
// island. A row runs once the overlay has let the keyboard go (a screen
// tool once it has left the screen too, so its frozen copy never holds
// it). "New" is one comparison: a feature `added` after `guideSeen`
// (state.json) is new, and a look at the map or the Settings app's
// Features writes today there (markSeen).
Singleton {
    id: root

    property bool shown: false
    // The monitor it shows on: the focused one when opened.
    property string screen: ""
    property string query: ""
    // The id of the row the keys or the pointer are on, and whether a key
    // put it there (its focus ring shows only then).
    property string selected: ""
    property bool keyed: false
    // The overlay holds the keyboard, and is mapped (up or fading out).
    property bool holdsKeys: false
    property bool mapped: false
    property var pending: null
    property bool pendingTool: false
    // The overlay's QQuickWindow by monitor, for the dev frame timing
    // (isladevframes, guide@DP-2).
    property var overlays: ({})

    function register(screenName, window) {
        overlays = Object.assign({}, overlays, {
            [screenName]: window
        });
    }

    // The ids that match `query`, in registry order (all with none).
    readonly property var matched: Registry.all(IslaState.featureView).filter(e => Registry.matches(e, query)).map(e => e.id)

    // Today, "YYYY-MM-DD" in local time, read when asked.
    function today() {
        return Qt.formatDate(new Date(), "yyyy-MM-dd");
    }

    // Before the first look, the last fourteen days' features are new.
    readonly property string seen: IslaState.saved.guideSeen
    readonly property string cutoff: seen !== "" ? seen : Qt.formatDate(new Date(Date.now() - 14 * 86400000), "yyyy-MM-dd")
    // Something landed after the last look: the panel tool's and the
    // Settings sidebar's dot.
    readonly property bool hasNew: Registry.newest(IslaState.featureView) > cutoff
    // The features new on this look, kept while it lasts.
    property var newIds: []

    function isNew(id) {
        return newIds.includes(id);
    }

    // A look at the features: what is new stays marked for this look, and
    // the next one starts from today.
    function markSeen() {
        const was = cutoff;
        newIds = Registry.all(IslaState.featureView).filter(e => e.added > was).map(e => e.id);
        if (seen !== today())
            IslaState.file.batch(() => IslaState.setIslandPref("guideSeen", today()));
    }

    function toggle() {
        if (shown)
            close();
        else
            open("", "");
    }

    function open(screenName, words) {
        if (Modal.up)
            return;
        query = words ?? "";
        keyed = false;
        selected = matched.length > 0 ? matched[0] : "";
        screen = IslaState.targetScreen(screenName ?? "");
        if (!shown)
            markSeen();
        shown = true;
    }

    function close() {
        shown = false;
    }

    function setQuery(words) {
        query = words;
        if (!matched.includes(selected))
            selected = matched.length > 0 ? matched[0] : "";
    }

    function select(id, byKey) {
        selected = id;
        keyed = byKey;
    }

    // Enter or a click: the row's feature, once the overlay let go.
    function run(id) {
        const e = Registry.byId(id, IslaState.featureView);
        if (!shown || !e || e.opens === false)
            return;
        const where = screen;
        close();
        pendingTool = e.tool === true;
        pending = () => FeatureActions.run(id, where, "guide");
        flushLater();
    }

    function flushLater() {
        if (pending === null)
            return;
        if (holdsKeys || pendingTool && mapped)
            settle.restart();
        else
            flush();
    }

    function flush() {
        settle.stop();
        const fn = pending;
        pending = null;
        if (fn)
            fn();
    }

    onHoldsKeysChanged: flushLater()
    onMappedChanged: flushLater()

    // A modal card, or a view a bind opens on an island, wins.
    Connections {
        target: Modal

        function onUpChanged() {
            if (Modal.up)
                root.close();
        }

        function onIslandKeys() {
            root.close();
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "custom" && event.data === "isla-guide toggle") // i18n: not text
                root.toggle();
        }
    }

    // The guard: what waits runs within 400 ms whatever the overlay does.
    Timer {
        id: settle

        interval: 400
        onTriggered: root.flush()
    }
}
