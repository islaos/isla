pragma ComponentBehavior: Bound

// The Control center's Steam Workshop page, 640 wide: the search field with its sort, the API key form when open (by itself with no key), the previews, then the count and Get in Steam.
import QtQuick
import qs.workshop.key
import qs.control
import qs.control.forms
import qs.control.parts
import qs.services.state
import qs.services.workshop
import qs.ui

// review/animated-wallpaper/ui-2, direction A: Wallhaven's page for
// Wallpaper Engine's Workshop. The head (back, "Steam Workshop", what it
// shows, the key button), the field, the grid, then the count at the left
// and Get in Steam at the right. A click chooses an item, a double click
// (or Enter on the chosen one) gets it: Steam opens the item's page,
// where the user subscribes. A search without a key opens the key form,
// which says where to get one. Showing the page lists the subscribed
// items too, for their check marks.
ControlPage {
    id: page

    property bool keyOpen: false
    property string selected: ""
    readonly property int selectedIndex: {
        Workshop.results.count;
        return Workshop.rows[selected] ?? -1;
    }
    readonly property KeyForm keyItem: keyForm.item as KeyForm

    cardWidth: 640
    title: "Steam Workshop" // i18n: not text
    sub: Workshop.keyed ? qsTrId("workshop.workshopPage.wallpaperEngineVideosRatedFor") : qsTrId("workshop.workshopPage.needsYourSteamWebApi")
    glyph: Theme.glyph.steam
    trailing: Component {
        WorkshopKeyButton {
            onClicked: page.toggleKey()
        }
    }
    sections: [view.keys.group("search", search.stops, search.stops, i => search.activate(i), (i, dir) => search.adjust(i, dir)), view.keys.group("key", page.keyItem?.stops ?? 0, 1, i => page.keyItem?.activate(i)), view.keys.group("tiles", Workshop.results.count, 4, i => page.choose(i)), view.keys.group("retry", results.canRetry ? 1 : 0, 1, () => Workshop.loadMore()), view.keys.group("buttons", selectedIndex >= 0 ? 1 : 0, 1, () => page.get())]
    onShownChanged: if (shown)
        Qt.callLater(search.focusInput)

    function toggleKey() {
        keyOpen = !keyOpen;
        if (keyOpen)
            Qt.callLater(() => page.keyItem?.focusField());
        else
            backToKeys("search", 0);
    }

    function choose(i) {
        const id = Workshop.results.get(i).item;
        if (id === selected)
            get();
        else
            selected = id;
    }

    function get() {
        if (selectedIndex >= 0)
            Workshop.get(selectedIndex);
    }

    function backToKeys(section, at) {
        view.keys.on = true;
        view.keys.sectionName = section;
        view.keys.index = at;
        view.keys.forceActiveFocus();
    }

    WorkshopLinks {
        page: page
        results: results
    }

    Reveal {
        width: parent.width
        height: search.height
        shown: page.shown
        delay: 80
        fromScale: 0.96

        WorkshopSearch {
            id: search

            focusIndex: page.view.keys.indexIn("search")
            onLeave: dir => dir < 0 ? page.backToKeys("head", 0) : page.backToKeys("search", dir)
        }
    }

    Loader {
        id: keyForm

        width: parent.width
        active: page.keyOpen
        visible: active

        sourceComponent: WorkshopKeyForm {
            shown: page.shown
            focusIndex: page.view.keys.indexIn("key")
            onClosed: page.toggleKey()
            onLeave: dir => page.backToKeys("key", dir > 0 ? 1 : 0)
        }
    }

    Reveal {
        width: parent.width
        height: results.height
        shown: page.shown
        delay: 120
        fromScale: 0.96

        WorkshopResults {
            id: results

            retryFocused: page.view.keys.indexIn("retry") === 0
            selected: page.selected
            focusIndex: page.view.keys.indexIn("tiles")
            onPicked: id => page.selected = id
            onApplied: index => {
                page.selected = Workshop.results.get(index).item;
                page.get();
            }
        }
    }

    Reveal {
        width: parent.width
        height: 36
        shown: page.shown
        delay: 160
        fromScale: 0.96

        WorkshopFoot {
            anchors.fill: parent
            canGet: page.selectedIndex >= 0
            focused: page.view.keys.indexIn("buttons") === 0
            onGetRequested: page.get()
        }
    }
}
