// Browser navigation: root pages for the tab, filter and query, drill-ins, back, and saving or restoring the place.
import QtQuick
import qs.apps.spotify.browse
import qs.apps.spotify
import qs.apps.spotify.browse.nav
import "../nav/pages.js" as Pages

// Every page change ends in placeMoved(), so SpotifyPlace saves the new place.
Item {
    id: nav

    required property Browser owner
    readonly property PageStack pages: owner.pageStack
    // A typed query waits for the debounce before it searches.
    readonly property bool busy: debounce.running

    function root() {
        pages.open(Pages.rootSpec(owner.section, owner.filter, owner.query, Spotify.contextUri), true);
        owner.selected = -1;
        owner.results.scrollTo(0, true);
        owner.results.swap(0);
        owner.placeMoved();
    }

    function reset(sec) {
        owner.section = sec;
        if (owner.field.text !== "")
            owner.field.text = "";
        root();
    }

    function setSection(sec) {
        if (sec !== owner.section || owner.depth !== 1 || owner.query !== "" || sec === "queue")
            reset(sec);
    }

    function setFilter(id) {
        owner.filter = id;
        root();
    }

    // The next sort of the list on top (Recently added or Your order, A to Z).
    function cycleSort() {
        const page = owner.page;
        const choices = page ? pages.choices[page.kind] : null;
        if (!choices)
            return false;
        pages.setSort(page.kind, Pages.cycle(choices, page.sort, 1));
        owner.selected = -1;
        owner.results.scrollTo(0, true);
        owner.placeMoved();
        return true;
    }

    function refreshLive() {
        if (owner.depth === 1 && owner.section === "queue" && owner.query === "")
            pages.load(owner.page, true);
    }

    // The top page keeps its scroll and keyboard selection (a page still
    // waiting to land on its saved place keeps that).
    function keepPlace() {
        const page = owner.page;
        if (!page || page.pendingPlace)
            return;
        page.lastSelected = owner.byKeyboard ? owner.selected : -1;
        page.scrollY = owner.results.offset();
    }

    // Pushes the page of an album, artist, playlist or show; arg is a
    // row's `open` ({ id, uri, title, image }).
    function openPage(kind, arg) {
        const spec = Pages.drillSpec(kind, arg);
        if (!spec)
            return false;
        keepPlace();
        pages.open(spec, false);
        owner.selected = -1;
        owner.results.scrollTo(0, true);
        owner.results.swap(1);
        owner.placeMoved();
        return true;
    }

    // Lands where the page was left: at once when its rows are here, else
    // once they load (a restored page under the top one).
    function settle() {
        const p = owner.page;
        if (p.rows.length === 0 || p.loading || p.progress >= 0) {
            p.pendingPlace = true;
            return;
        }
        p.pendingPlace = false;
        owner.results.scrollTo(p.scrollY, true);
        owner.select(p.lastSelected < owner.rows.length ? p.lastSelected : -1, true);
    }

    function back() {
        if (owner.depth <= 1)
            return false;
        pages.pop();
        owner.results.swap(-1);
        settle();
        owner.placeMoved();
        return true;
    }

    // The query changed: empty goes back to the tab, typed waits for the debounce.
    function queried() {
        if (owner.restoring)
            return;
        if (owner.query === "") {
            owner.filter = "all";
            debounce.stop();
            root();
        } else {
            debounce.restart();
        }
    }

    // A page finished loading: put it where it was left, or step back from a gone one.
    function loaded(p, first) {
        if (p !== owner.page)
            return;
        // Only a page put back from a saved place steps back when it is
        // gone; one opened by hand keeps its error and Try again.
        if (p.missing && p.restored && owner.depth > 1)
            back();
        else if (p.pendingPlace)
            settle();
        else if (first && p.kind === "search")
            owner.move(1);
    }

    Timer {
        id: debounce

        interval: 220
        onTriggered: nav.root()
    }
}
