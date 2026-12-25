pragma ComponentBehavior: Bound
// Spotify browser: the search field, the tabs or type filters, and one list of pages with drill-ins, which it can save and put back.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.nav
import qs.apps.spotify.browse.results
import qs.apps.spotify.browse.control
import qs.ui
import "browse-keys.js" as BrowseKeys
import "nav/pages.js" as Pages
import "nav/index-keys.js" as IndexKeys
import qs.apps.spotify.browse.bar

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
    property bool restoring: false

    readonly property alias pageStack: pages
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

    function reset(sec) {
        nav.reset(sec);
    }
    function setSection(sec) {
        nav.setSection(sec);
    }
    function cycleSection(delta) {
        nav.reset(Pages.cycle(Pages.TABS, section, delta));
    }
    function setFilter(id) {
        nav.setFilter(id);
    }
    function cycleSort() {
        return nav.cycleSort();
    }
    function refreshLive() {
        nav.refreshLive();
    }
    function retry() {
        pages.load(page, true);
    }
    function openPage(kind, arg) {
        return nav.openPage(kind, arg);
    }
    function back() {
        return nav.back();
    }
    // The place as data (place/place.js), for SpotifyPlace.
    function place() {
        return where.snapshot();
    }
    // Puts a saved place back; false when it holds no pages.
    function restorePlace(saved) {
        return where.restorePlace(saved);
    }

    function select(i, keyboard) {
        pick.select(i, keyboard);
    }
    function move(delta) {
        pick.move(delta);
    }
    function jump(toEnd) {
        pick.jump(toEnd);
    }
    function open(index) {
        return pick.open(index);
    }
    function activate(index) {
        return pick.activate(index);
    }
    function pickCard(card) {
        pick.pickCard(card);
    }
    function queueSelected() {
        pick.queueSelected();
    }
    function moveQueued(delta) {
        return pick.moveQueued(delta);
    }
    function removeSelected() {
        pick.removeSelected();
    }

    function flashQueueCount() {
        tabs.flashCount();
    }
    function focusField(text) {
        field.focusField(text);
    }
    function clearField() {
        field.text = "";
    }
    // Browse-only keys (browse-keys.js), ahead of the view's key model.
    function handleKey(event, inField) {
        return BrowseKeys.handle(browser, event, inField);
    }

    onShownChanged: if (shown)
        pages.refreshStale()
    onQueryChanged: nav.queried()
    onRowsChanged: pick.rowsMoved()

    PageStack {
        id: pages

        onLoaded: (p, fromCache, first) => nav.loaded(p, first)
    }

    BrowserNav {
        id: nav

        owner: browser
    }

    BrowserPlace {
        id: where

        owner: browser
        nav: nav
    }

    BrowserPick {
        id: pick

        owner: browser
    }

    Component {
        id: sortControl

        PageSort {
            owner: browser
        }
    }

    BrowseChrome {
        id: chrome

        anchors.fill: parent
        browser: browser
        pages: pages
        busy: nav.busy
        sortComponent: sortControl
    }
}
