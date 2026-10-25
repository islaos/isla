pragma ComponentBehavior: Bound
// Spotify browser: the search field, the tabs or type filters, and one list of pages with drill-ins, which it can save and put back.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.nav
import qs.apps.spotify.browse.results
import qs.apps.spotify.browse.results.kit
import qs.ui
import "selection.js" as Selection
import "browse-keys.js" as BrowseKeys
import "row-actions.js" as RowActions
import "nav/pages.js" as Pages
import "nav/index-keys.js" as IndexKeys
import "place/place.js" as Place

// 580 x 380: the field (52), the bar (34: tabs Home / Playlists / Albums /
// Artists / Liked / Recent / Queue, type filters while a query is typed,
// or the drill header) and the 564 x 288 list pane at (8, 92). The view
// puts the mini player under it. Each drill-in is a page on a stack keeping
// its selection, scroll and sort; place() and restorePlace() turn all of it
// into data and back (SpotifyPlace keeps it across opens and restarts).
// Keys arrive through `keyHandler` (the view's model) from the field;
// `handleKey` takes the browse-only keys first.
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
    property bool _restoring: false

    readonly property var page: pages.page
    readonly property var rows: page && page.kind === "queue" ? Pages.queueRows(pages.rows, Spotify.queuedByYou) : pages.rows
    readonly property int depth: pages.depth
    readonly property var selectedRow: selected >= 0 && selected < rows.length ? rows[selected] : null
    readonly property string query: field ? field.text.trim() : ""
    readonly property bool inField: field ? field.inputFocused : false
    // For the dev harness: the page cache (cleared between scenes) and the
    // list (scrollTo pins a scene's scroll).
    property alias pageCache: pages.cache
    readonly property ResultList list: chrome.results
    readonly property SearchField field: chrome.field
    readonly property ResultList results: chrome.results
    readonly property SectionTabs tabs: chrome.tabs
    readonly property var keys: {
        pages.revision;
        return IndexKeys.keysOf(page);
    }

    // Emitted after Enter or a click started something.
    signal played
    // The page, tab, query or sort changed: the place is worth saving.
    signal placeMoved

    implicitHeight: 380

    function root() {
        pages.open(Pages.rootSpec(section, filter, query, Spotify.contextUri), true);
        selected = -1;
        results.scrollTo(0, true);
        results.swap(0);
        placeMoved();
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

    // The next sort of the list on top (Recently added or Your order, A to Z).
    function cycleSort() {
        const choices = page ? pages.choices[page.kind] : null;
        if (!choices)
            return false;
        pages.setSort(page.kind, Pages.cycle(choices, page.sort, 1));
        selected = -1;
        results.scrollTo(0, true);
        placeMoved();
        return true;
    }

    function refreshLive() {
        if (depth === 1 && section === "queue" && query === "")
            pages.load(page, true);
    }

    function retry() {
        pages.load(page, true);
    }

    function select(i, keyboard) {
        selected = i;
        byKeyboard = keyboard;
        if (keyboard)
            results.ensureVisible(i);
    }

    function move(delta) {
        // A selection scrolled out of view is left behind: the keys start
        // from the rows on screen.
        const kept = selected >= 0 && selected >= results.first && selected <= results.last;
        const i = Selection.step(rows, kept ? selected : results.edgeRow(delta > 0), delta);
        if (i >= 0)
            select(i, true);
    }

    // Home and End: the first or the last row of the list.
    function jump(toEnd) {
        move(toEnd ? rows.length : -rows.length);
        if (!toEnd)
            results.scrollTo(0);
    }

    function activate(index) {
        return RowActions.activate(browser, Spotify, index);
    }

    function pickCard(card) {
        RowActions.pickCard(browser, Spotify, card);
    }

    function queueSelected() {
        RowActions.queueSelected(browser, Spotify);
    }

    function flashQueueCount() {
        tabs.flashCount();
    }

    function open(index) {
        const row = rows[index];
        return row && row.open ? openPage(row.open.kind, row.open) : false;
    }

    // The top page keeps its scroll and keyboard selection (a page still
    // waiting to land on its saved place keeps that).
    function keepPlace() {
        if (!page || page.pendingPlace)
            return;
        page.lastSelected = byKeyboard ? selected : -1;
        page.scrollY = results.offset();
    }

    // Pushes the page of an album, artist, playlist or show; arg is a
    // row's `open` ({ id, uri, title, image }).
    function openPage(kind, arg) {
        const spec = Pages.drillSpec(kind, arg);
        if (!spec)
            return false;
        keepPlace();
        pages.open(spec, false);
        selected = -1;
        results.scrollTo(0, true);
        results.swap(1);
        placeMoved();
        return true;
    }

    // Lands where the page was left: at once when its rows are here, else
    // once they load (a restored page under the top one).
    function settle() {
        const p = page;
        if (p.rows.length === 0 || p.loading || p.progress >= 0) {
            p.pendingPlace = true;
            return;
        }
        p.pendingPlace = false;
        results.scrollTo(p.scrollY, true);
        select(p.lastSelected < rows.length ? p.lastSelected : -1, true);
    }

    function back() {
        if (depth <= 1)
            return false;
        pages.pop();
        results.swap(-1);
        settle();
        placeMoved();
        return true;
    }

    // The place as data (place/place.js), for SpotifyPlace.
    function place() {
        keepPlace();
        return Place.snapshot(browser, pages.stack, pages.sorts);
    }

    // Puts a saved place back; false when it holds no pages.
    function restorePlace(saved) {
        const specs = Place.specsOf(saved, Spotify.contextUri);
        if (!specs)
            return false;
        _restoring = true;
        section = Place.sectionOf(saved);
        filter = Place.filterOf(saved);
        field.text = typeof saved.query === "string" ? saved.query.trim() : "";
        pages.sorts = Place.sortsOf(saved, pages.sorts, pages.choices);
        pages.restore(specs);
        _restoring = false;
        selected = -1;
        results.scrollTo(0, true);
        settle();
        return true;
    }

    function focusField(text) {
        field.focusField(text);
    }

    function clearField() {
        field.text = "";
    }

    function moveQueued(delta) {
        return RowActions.moveQueued(browser, Spotify, delta);
    }

    function removeSelected() {
        results.queue.removeAt(selected);
    }

    // Browse-only keys (browse-keys.js), ahead of the view's key model.
    function handleKey(event, inField) {
        return BrowseKeys.handle(browser, event, inField);
    }

    onShownChanged: if (shown)
        pages.refreshStale()
    onQueryChanged: {
        if (_restoring)
            return;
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
            if (p !== browser.page)
                return;
            // Only a page put back from a saved place steps back when it is
            // gone; one opened by hand keeps its error and Try again.
            if (p.missing && p.restored && browser.depth > 1)
                browser.back();
            else if (p.pendingPlace)
                browser.settle();
            else if (first && p.kind === "search")
                browser.move(1);
        }
    }

    Timer {
        id: debounce

        interval: 220
        onTriggered: browser.root()
    }

    Component {
        id: sortControl

        SortButton {
            // The page is mutated in place: revision re-reads it.
            label: browser.page && pages.revision >= 0 ? Pages.sortLabel(browser.page.sort) : ""
            loaded: browser.page && pages.revision >= 0 && browser.page.progress >= 0 ? browser.page.progress : -1
            total: browser.page && pages.revision >= 0 ? browser.page.total : 0
            onClicked: browser.cycleSort()
        }
    }

    BrowseChrome {
        id: chrome

        anchors.fill: parent
        browser: browser
        pages: pages
        busy: debounce.running
        sortComponent: sortControl
    }
}
