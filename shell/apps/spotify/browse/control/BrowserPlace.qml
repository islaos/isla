// Browser place: the pages, tab, filter and query as data for SpotifyPlace, and the way back from it.
import QtQuick
import qs.apps.spotify.browse
import qs.apps.spotify
import qs.apps.spotify.browse.nav
import "../place/place.js" as Place

QtObject {
    id: place

    required property Browser owner
    required property BrowserNav nav
    readonly property PageStack pages: owner.pageStack

    // The place as data (place/place.js), for SpotifyPlace.
    function snapshot() {
        nav.keepPlace();
        return Place.snapshot(owner, pages.stack, pages.sorts);
    }

    // Puts a saved place back; false when it holds no pages.
    function restorePlace(saved) {
        const specs = Place.specsOf(saved, Spotify.contextUri);
        if (!specs)
            return false;
        owner.restoring = true;
        owner.section = Place.sectionOf(saved);
        owner.filter = Place.filterOf(saved);
        owner.field.text = typeof saved.query === "string" ? saved.query.trim() : "";
        pages.sorts = Place.sortsOf(saved, pages.sorts, pages.choices);
        pages.restore(specs);
        owner.restoring = false;
        owner.selected = -1;
        owner.results.scrollTo(0, true);
        nav.settle();
        return true;
    }
}
