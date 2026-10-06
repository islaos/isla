pragma ComponentBehavior: Bound
// Spotify browser: the search field, the tabs or type filters, and one list of pages with drill-ins.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.results
import qs.ui
import "selection.js" as Selection
import "pages.js" as Pages
import "browse-keys.js" as BrowseKeys

// 580 x 380: the field (52), the bar (34: tabs Home / Playlists / Liked /
// Recent / Queue, type filters while a query is typed, or the drill header)
// and the 564 x 288 list pane at (8, 92). The view puts the mini player
// under it. Each drill-in is a page on a stack keeping its selection and
// scroll. Keys arrive through `keyHandler` (the view's model) from the
// field; `handleKey` takes the browse-only keys first.
Item {
    id: browser

    property bool shown: false
    // function(event, inField) -> bool, owned by the view.
    property var keyHandler: null

    property string section: "home"
    property string filter: "all"
    property int selected: -1
    property bool byKeyboard: true
    // Isla's queue index to select once the rows follow a reorder.
    property int pendingQueued: -1

    readonly property var page: pages.page
    readonly property var rows: page && page.kind === "queue" ? Pages.queueRows(pages.rows, Spotify.queuedByYou) : pages.rows
    readonly property int depth: pages.depth
    readonly property var selectedRow: selected >= 0 && selected < rows.length ? rows[selected] : null
    readonly property string query: field.text.trim()
    readonly property bool inField: field.inputFocused
    // For the dev harness: the page cache (cleared between scenes) and the
    // list (scrollTo pins a scene's scroll).
    property alias pageCache: pages.cache
    readonly property alias list: results

    // Emitted after Enter or a click started something.
    signal played

    implicitHeight: 380

    function root() {
        pages.open(Pages.rootSpec(section, filter, query, Spotify.contextUri), true);
        selected = -1;
        results.scrollTo(0, true);
        results.swap(0);
    }

    function reset(sec) {
        section = sec;
        if (field.text !== "")
            field.text = "";
        root();
    }

    function setSection(sec) {
        if (sec !== section || depth !== 1 || query !== "" || sec === "queue")
            reset(sec);
    }

    function cycleSection(delta) {
        reset(Pages.cycle(Pages.TABS, section, delta));
    }

    function setFilter(id) {
        filter = id;
        root();
    }

    function refreshLive() {
        if (depth === 1 && section === "queue" && query === "")
            pages.load(page, true);
    }

    function select(i, keyboard) {
        selected = i;
        byKeyboard = keyboard;
        if (keyboard)
            results.ensureVisible(i);
    }

    function move(delta) {
        const i = Selection.step(rows, selected, delta);
        if (i >= 0)
            select(i, true);
    }

    // Enter: play the row (Isla's queued rows play now and leave the
    // list), open it when it has nothing to play, or retry a failed page.
    function activate(index) {
        if (page && page.error !== "") {
            pages.load(page, true);
            return false;
        }
        const at = index === undefined ? selected : index;
        const row = rows[at];
        if (!row)
            return false;
        if (row.inQueue !== undefined) {
            Spotify.play({ uris: [row.uri] });
            Spotify.queueRemove(row.inQueue);
        } else if (!Spotify.activate(row)) {
            return open(at);
        }
        played();
        return true;
    }

    // A Home card: open its page, or play it (Liked Songs).
    function pickCard(card) {
        if (card.open)
            openPage(card.open.kind, card.open);
        else if (Spotify.activate(card))
            played();
    }

    function queueSelected() {
        const row = selectedRow;
        if (!row || !row.queueable)
            return;
        if (query !== "")
            tabs.flashCount();
        Spotify.addToQueue(row);
        results.flashRow(selected);
    }

    function open(index) {
        const row = rows[index];
        return row && row.open ? openPage(row.open.kind, row.open) : false;
    }

    // Pushes the page of an album, artist, playlist or show; arg is a
    // row's `open` ({ id, uri, title, image }).
    function openPage(kind, arg) {
        const spec = Pages.drillSpec(kind, arg);
        if (!spec)
            return false;
        if (page) {
            page.lastSelected = selected;
            page.scrollY = results.scrollY;
        }
        pages.open(spec, false);
        selected = -1;
        results.scrollTo(0, true);
        results.swap(1);
        return true;
    }

    function back() {
        if (depth <= 1)
            return false;
        pages.pop();
        results.swap(-1);
        results.scrollTo(page.scrollY, true);
        select(page.lastSelected < rows.length ? page.lastSelected : -1, true);
        return true;
    }

    function focusField(text) {
        field.focusField(text);
    }

    function clearField() {
        field.text = "";
    }

    function moveQueued(delta) {
        const row = selectedRow;
        if (!row || row.inQueue === undefined)
            return false;
        pendingQueued = Math.max(0, Math.min(Spotify.queuedByYou.length - 1, row.inQueue + delta));
        if (pendingQueued !== row.inQueue)
            Spotify.queueMove(row.inQueue, delta);
        return true;
    }

    function removeSelected() {
        results.removeAt(selected);
    }

    // Browse-only keys (browse-keys.js), ahead of the view's key model.
    function handleKey(event, inField) {
        return BrowseKeys.handle(browser, event, inField);
    }

    onQueryChanged: {
        if (query === "") {
            filter = "all";
            debounce.stop();
            root();
        } else {
            debounce.restart();
        }
    }
    onRowsChanged: {
        const i = pendingQueued >= 0 ? rows.findIndex(r => r.inQueue === browser.pendingQueued) : -1;
        pendingQueued = -1;
        if (i >= 0)
            select(i, true);
        else if (selected >= rows.length)
            selected = -1;
    }

    PageStack {
        id: pages

        onLoaded: (p, fromCache, first) => {
            if (p === browser.page && first && p.kind === "search")
                browser.move(1);
        }
    }

    Timer {
        id: debounce

        interval: 220
        onTriggered: browser.root()
    }

    Reveal {
        shown: browser.shown
        delay: 40
        width: parent.width
        height: 52
        fromScale: 0.97

        SearchField {
            id: field

            anchors.fill: parent
            keyHandler: browser.keyHandler
            busy: debounce.running
        }
    }

    Reveal {
        shown: browser.shown
        delay: 80
        y: 52
        width: parent.width
        height: 34
        fromScale: 0.98

        SectionTabs {
            id: tabs

            anchors.fill: parent
            mode: browser.depth > 1 ? "drill" : browser.query !== "" ? "filters" : "tabs"
            section: browser.section
            filter: browser.filter
            drillTitle: !browser.page ? "" : browser.page.title || (browser.rows.length > 0 && browser.rows[0].kind === "hero" ? browser.rows[0].title : "")
            drillKind: browser.page ? browser.page.kindLabel : ""
            queueCount: Spotify.queuedByYou.length
            queueHint: browser.byKeyboard && browser.selectedRow !== null && browser.selectedRow.queueable === true
            onSectionPicked: id => browser.setSection(id)
            onFilterPicked: id => browser.setFilter(id)
            onBackClicked: browser.back()
        }
    }

    Reveal {
        shown: browser.shown
        delay: 110
        x: 8
        y: 92
        width: 564
        height: 288
        fromScale: 0.98
        transformOrigin: Item.Top

        ResultList {
            id: results

            width: parent.width
            height: parent.height
            rows: browser.rows
            selected: browser.selected
            byKeyboard: browser.byKeyboard
            stale: debounce.running && browser.query !== ""
            loading: pages.loading && browser.rows.length === 0
            error: pages.error
            roundSkeleton: browser.page !== null && browser.page.kind === "artist"
            emptyCopy: Pages.emptyOf(browser.page, browser.query)
            heroComponent: Component {
                DrillHero {
                    row: browser.rows.length > 0 ? browser.rows[0] : ({})
                    onPlayed: browser.played()
                }
            }
            onHovered: i => browser.select(i, false)
            onPointerLeft: if (!browser.byKeyboard) browser.selected = -1
            onPicked: i => browser.activate(i)
            onOpened: i => browser.open(i)
            onCardPicked: card => browser.pickCard(card)
            onMoveQueued: (from, to) => Spotify.queueMove(from, to - from)
            onRemoveQueued: i => Spotify.queueRemove(i)
            onRetry: pages.load(browser.page, true)
            onEndReached: pages.loadMore()
        }
    }
}
