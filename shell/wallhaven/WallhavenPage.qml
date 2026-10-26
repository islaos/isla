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

    // The keys again, at `section`'s stop `at`.
    function backToKeys(section, at) {
        view.keys.on = true;
        view.keys.sectionName = section;
        view.keys.index = at;
        view.keys.forceActiveFocus();
    }

    Connections {
        target: Wallhaven

        function onNotice(text) {
            page.view.toast(text);
        }
    }

    Connections {
        target: page.view.keys

        function onIndexChanged() {
            const i = page.view.keys.indexIn("tiles");
            if (i >= 0)
                results.reveal(i);
        }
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

    // Built only while open: the page opens without their dozens of rows
    // and controls (a stall on a slow CPU otherwise).
    Loader {
        id: keyForm

        width: parent.width
        active: page.keyOpen
        visible: active

        sourceComponent: KeyForm {
            service: Wallhaven
            hint: "Your key is under Account settings on wallhaven.cc. It lets NSFW results show, and Isla keeps it in the keyring, never in its files."
            shown: page.shown
            delay: 0
            focusIndex: page.view.keys.indexIn("key")
            onClosed: page.toggleKey()
            onLeave: dir => page.backToKeys("key", dir > 0 ? 1 : 0)
        }
    }

    Loader {
        id: filters

        width: parent.width
        active: page.filtersOpen
        visible: active

        sourceComponent: FiltersGroup {
            shown: page.shown
            delay: 0
            focusIndex: page.view.keys.indexIn("filters")
            onDone: page.backToKeys("filters", 6)
        }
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

    Reveal {
        width: parent.width
        height: 36
        shown: page.shown
        delay: 160
        fromScale: 0.96

        Text {
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            width: buttons.x - 12 - x
            elide: Text.ElideRight
            visible: Wallhaven.total > 0
            text: Wallhaven.total === 1 ? "1 wallpaper" : Wallhaven.total + " wallpapers"
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }

        Row {
            id: buttons

            anchors.right: parent.right
            spacing: 8

            PillButton {
                text: "Download"
                glyph: Theme.glyph.download
                available: page.canAct
                focused: page.view.keys.indexIn("buttons") === 0
                onClicked: page.act(false)
            }
            PillButton {
                text: "Set as wallpaper"
                primary: true
                available: page.canAct
                focused: page.view.keys.indexIn("buttons") === 1
                onClicked: page.act(true)
            }
        }
    }
}
