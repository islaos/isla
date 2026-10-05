// Spotify search and library browser, with drill-in pages for albums, artists and playlists.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.results
import qs.ui
import "selection.js" as Selection

// Search and library. A search field on top, the lists as tabs under it,
// and one list that can drill into albums, artists and your own playlists
// (each drill is a page on a stack; Left or Esc pops it). Keys arrive
// through `keyHandler` (set by SpotifyView) so the field and the list share
// one keyboard model.
Item {
    id: browser

    property bool shown: false
    // function(event, inField) -> bool, owned by the view.
    property var keyHandler: null

    readonly property int searchHeight: 52
    readonly property int tabsHeight: 30
    readonly property int rowHeight: 46
    readonly property int visibleRows: 6

    readonly property var sections: [
        { id: "search", label: "Search" },
        { id: "playlists", label: "Playlists" },
        { id: "liked", label: "Liked Songs" },
        { id: "queue", label: "Queue" },
        { id: "devices", label: "Devices" }
    ]
    property string section: "search"
    readonly property var page: pages.page
    readonly property var rows: pages.rows
    readonly property int depth: pages.depth
    readonly property var selectedRow: selected >= 0 && selected < rows.length ? rows[selected] : null
    property int selected: -1
    readonly property string query: field.text.trim()
    readonly property bool inField: field.inputFocused

    // Emitted after Enter or a click started something.
    signal played

    implicitHeight: searchHeight + tabsHeight + 6 + visibleRows * rowHeight

    function rootSpec(sec) {
        if (sec === "search")
            return query === "" ? { key: "recent", kind: "recent" } : { key: "search:" + query, kind: "search", arg: query };
        return { key: sec, kind: sec };
    }

    function reset(sec) {
        section = sec;
        const p = pages.make(rootSpec(sec));
        pages.replace(p);
        selected = -1;
        pages.load(p, p.kind === "queue" || p.kind === "devices");
        results.swap(0);
    }

    // Queue and devices go stale the moment you leave them; reload on entry.
    function setSection(sec) {
        if (sec !== section || depth !== 1 || sec === "queue" || sec === "devices")
            reset(sec);
    }

    function refreshLive() {
        if (depth === 1 && (section === "queue" || section === "devices"))
            pages.load(page, true);
    }

    function cycleSection(delta) {
        let at = 0;
        for (let i = 0; i < sections.length; i++)
            if (sections[i].id === section)
                at = i;
        reset(sections[(at + delta + sections.length) % sections.length].id);
    }

    function selectFirst() {
        const i = Selection.first(rows);
        if (i >= 0)
            select(i);
        else
            selected = -1;
    }

    function select(i) {
        selected = i;
        results.positionAt(i);
        if (i >= rows.length - 4)
            pages.loadMore();
    }

    function move(delta) {
        if (rows.length === 0)
            return;
        const i = Selection.step(rows, selected, delta);
        if (i >= 0)
            select(i);
    }

    // Enter: play the selected row, or retry a page that failed to load.
    function activate(index) {
        if (page && page.error !== "") {
            pages.load(page, true);
            return false;
        }
        const at = index === undefined ? selected : index;
        const row = rows[at];
        if (!row)
            return false;
        if (Spotify.activate(row)) {
            played();
            return true;
        }
        return open(at);
    }

    function queueSelected() {
        const row = selectedRow;
        if (row && row.queueable)
            Spotify.addToQueue(row);
    }

    function open(index) {
        const row = rows[index];
        if (!row || !row.open)
            return false;
        page.lastSelected = selected;
        const p = pages.make({ key: row.open.kind + ":" + row.open.id, kind: row.open.kind, arg: row.open }, row.open.title);
        pages.push(p);
        selected = -1;
        pages.load(p, false);
        results.swap(1);
        return true;
    }

    function back() {
        if (depth <= 1)
            return false;
        pages.pop();
        results.swap(-1);
        if (page.lastSelected >= 0)
            select(page.lastSelected);
        else
            selectFirst();
        return true;
    }

    function focusField(text) {
        field.focusField(text);
    }

    function clearField() {
        field.text = "";
    }

    onQueryChanged: searchDebounce.restart()

    PageStack {
        id: pages

        onLoaded: (p, fromCache, first) => {
            if (p === browser.page && (fromCache || first || browser.selected >= p.rows.length))
                browser.selectFirst();
        }
    }

    Timer {
        id: searchDebounce

        interval: 220
        onTriggered: {
            if (browser.section === "search" && browser.depth >= 1) {
                const p = pages.make(browser.rootSpec("search"));
                pages.replace(p);
                browser.selected = -1;
                pages.load(p, false);
            }
        }
    }

    // Keep the queue honest as songs change.
    Connections {
        target: Spotify

        function onTrackChanged() {
            if (browser.shown && browser.page && browser.page.kind === "queue")
                pages.load(browser.page, true);
        }
    }

    Reveal {
        shown: browser.shown
        delay: 40
        width: parent.width
        height: browser.searchHeight
        fromScale: 0.97

        SearchField {
            id: field

            anchors.fill: parent
            keyHandler: browser.keyHandler
            onEntered: {
                if (browser.section !== "search")
                    browser.reset("search");
            }
        }
    }

    Reveal {
        shown: browser.shown
        delay: 80
        y: browser.searchHeight
        width: parent.width
        height: browser.tabsHeight
        fromScale: 0.98

        SectionTabs {
            anchors.fill: parent
            sections: browser.sections
            current: browser.section
            active: browser.depth <= 1
            queueHint: browser.selectedRow !== null && browser.selectedRow.queueable === true
            onPicked: id => browser.setSection(id)
        }

        // Inside an album, artist or playlist: where you are, and the way back.
        DrillHeader {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            page: browser.page
            active: browser.depth > 1
            onBackClicked: browser.back()
        }
    }

    Reveal {
        shown: browser.shown
        delay: 110
        x: 8
        y: browser.searchHeight + browser.tabsHeight + 6
        width: parent.width - 16
        height: browser.visibleRows * browser.rowHeight
        fromScale: 0.98
        transformOrigin: Item.Top

        ResultList {
            id: results

            width: parent.width
            height: parent.height
            rows: browser.rows
            selected: browser.selected
            rowHeight: browser.rowHeight
            page: browser.page
            loading: pages.loading
            error: pages.error
            revision: pages.revision
            query: browser.query
            onHovered: i => browser.selected = i
            onPicked: i => browser.activate(i)
            onOpened: i => browser.open(i)
            onEndReached: pages.loadMore()
        }
    }
}
