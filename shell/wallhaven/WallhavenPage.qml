pragma ComponentBehavior: Bound

// The Control center's Wallhaven page, 640 wide: the search field with its sort, the API key and the filters when open, the results, then Download and Set as wallpaper.
import QtQuick
import qs.control
import qs.control.forms
import qs.control.parts
import qs.services.state
import qs.services.wallhaven
import qs.ui
import qs.wallhaven.filters

// The concept's `wallhaven` scene: the head (back, "Wallhaven", the
// filters in words, the key button), the field, the grid, and the two
// buttons at the right with the count of results at the left. A click
// chooses a wallpaper, a double click (or Enter on the chosen one) sets
// it. Showing the page searches when the filters changed since the last
// time (Wallhaven.show); hiding it drops the thumbnails still waiting.
// The words take the keyboard as the page shows, so typing searches at
// once; Tab or Esc hands the keys to the page's stops.
ControlPage {
    id: page

    property bool filtersOpen: false
    property bool keyOpen: false
    property string selected: ""
    readonly property int selectedIndex: {
        Wallhaven.results.count;
        return Wallhaven.rows[selected] ?? -1;
    }
    readonly property bool canAct: selectedIndex >= 0 && Wallhaven.busy === ""
    // The key form and the filters while open, null otherwise.
    readonly property KeyForm keyItem: keyForm.item as KeyForm
    readonly property FiltersGroup filtersItem: filters.item as FiltersGroup

    cardWidth: 640
    title: "Wallhaven"
    sub: Wallhaven.summary
    glyph: Theme.glyph.imageSearch
    trailing: Component {
        RoundButton {
            label: "API key, kept in the keyring"
            glyph: Theme.glyph.key
            onClicked: page.toggleKey()
        }
    }
    sections: [
        view.keys.group("search", search.stops, search.stops, i => search.activate(i), (i, dir) => search.adjust(i, dir)),
        view.keys.group("key", page.keyItem?.stops ?? 0, 1, i => page.keyItem?.activate(i)),
        view.keys.group("filters", page.filtersItem?.stops ?? 0, 1, i => page.filtersItem?.activate(i), (i, dir) => page.filtersItem?.adjust(i, dir) ?? false),
        view.keys.group("tiles", Wallhaven.results.count, 4, i => page.choose(i)),
        view.keys.group("retry", results.canRetry ? 1 : 0, 1, () => Wallhaven.loadMore()),
        view.keys.group("buttons", canAct ? 2 : 0, 2, i => page.act(i === 1))
    ]
    onShownChanged: {
        if (shown) {
            Wallhaven.show();
            Qt.callLater(search.focusInput);
        } else {
            Wallhaven.hide();
        }
    }

    function toggleKey() {
        keyOpen = !keyOpen;
        if (keyOpen)
            Qt.callLater(() => page.keyItem?.focusField());
        else
            backToKeys("search", 0);
    }

    // Enter on a tile chooses it; on the chosen one, sets it.
    function choose(i) {
        const id = Wallhaven.results.get(i).wallpaper;
        if (id === selected)
            act(true);
        else
            selected = id;
    }

    function act(apply) {
        if (canAct)
            Wallhaven.download(selectedIndex, apply);
    }

    WallhavenLinks {
        page: page
        results: results
    }

    Reveal {
        width: parent.width
        height: search.height
        shown: page.shown
        delay: 80
        fromScale: 0.96

        SearchField {
            id: search

            filtersOpen: page.filtersOpen
            focusIndex: page.view.keys.indexIn("search")
            onToggleFilters: page.filtersOpen = !page.filtersOpen
            // Esc rings the field, Tab the filters button, back the head.
            onLeave: dir => dir < 0 ? page.backToKeys("head", 0) : page.backToKeys("search", dir)
        }
    }

    WallhavenKey {
        id: keyForm

        page: page
    }

    WallhavenFilters {
        id: filters

        page: page
    }

    Reveal {
        width: parent.width
        height: results.height
        shown: page.shown
        delay: 120
        fromScale: 0.96

        WallhavenResults {
            id: results

            retryFocused: page.view.keys.indexIn("retry") === 0
            selected: page.selected
            focusIndex: page.view.keys.indexIn("tiles")
            onPicked: id => page.selected = id
            onApplied: index => {
                page.selected = Wallhaven.results.get(index).wallpaper;
                page.act(true);
            }
        }
    }

    WallhavenFooter {
        page: page
    }
}
