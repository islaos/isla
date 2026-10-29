pragma ComponentBehavior: Bound

// The Wallhaven page's results: the grid of thumbnails, four across and two rows tall, loading the next page near its end, with its loading, empty and error states.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.services.wallhaven
import qs.ui.scroll

// The concept's `wallhaven` scene: 4 columns 8 apart, tiles 16:9, two rows
// in view; the grid scrolls past them and asks for the next page when its
// last row comes into view (GridView: only the tiles in view and its
// cache exist, and each asks for its own thumbnail once). A first page on
// its way shows eight `raised` boxes with the loading bar at their foot; a
// next page, the bar under the grid. A failed first page says why in the
// grid's place; a failed next page says it under the grid, which keeps its
// results and height. None found says what to try. `selected` is the chosen wallpaper's id;
// `focusIndex` the hub keys' tile (-1 none).
Item {
    id: results

    property string selected: ""
    property int focusIndex: -1
    // The hub keys are on Try again.
    property bool retryFocused: false
    readonly property bool canRetry: retry.visible

    signal picked(string wallpaper)
    signal applied(int index)

    readonly property real tileWidth: Math.floor((width - 24) / 4)
    readonly property real tileHeight: Math.round(tileWidth * 9 / 16)
    readonly property real gridHeight: 2 * tileHeight + 8
    readonly property bool first: Wallhaven.searching && Wallhaven.results.count === 0
    readonly property bool filled: Wallhaven.results.count > 0
    // Under the grid, where "Loading more" goes: a next page on its way,
    // or the error of one that failed (the results stay above it).
    readonly property real foot: more.visible ? 12 : filled && Wallhaven.error !== "" ? 8 + Math.max(error.height, retry.height) : 0

    // Brings tile `i` into the grid's view.
    function reveal(i) {
        grid.positionViewAtIndex(i, GridView.Contain);
    }

    width: parent ? parent.width : 0
    height: filled || first ? gridHeight + foot : Wallhaven.error !== "" ? error.height : empty.height

    GridView {
        id: grid

        width: parent.width + 8
        height: results.gridHeight + 8
        visible: count > 0
        cellWidth: results.tileWidth + 8
        cellHeight: results.tileHeight + 8
        // One row past the view, not Qt's 320 px (three rows here): fewer
        // tiles to build as the page opens.
        cacheBuffer: cellHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        model: Wallhaven.results
        onAtYEndChanged: if (atYEnd)
            Wallhaven.loadMore()

        // Role properties, not `model`: a new search clears the model while
        // its delegates are still on their way out, and `model` goes null.
        delegate: Item {
            id: cell

            required property int index
            required property string wallpaper
            required property string thumb
            required property bool broken
            required property string pixels
            required property string purity

            width: grid.cellWidth
            height: grid.cellHeight
            // A tile asks for its thumbnail as it is built and drops it,
            // if still queued, as it goes (a flick past many pages).
            Component.onCompleted: Wallhaven.showTile(index)
            Component.onDestruction: Wallhaven.dropThumb(wallpaper)

            WallhavenTile {
                width: results.tileWidth
                height: results.tileHeight
                thumb: cell.thumb
                broken: cell.broken
                pixels: cell.pixels
                purity: cell.purity
                selected: cell.wallpaper === results.selected
                focused: results.focusIndex === cell.index
                downloading: Wallhaven.busy === cell.wallpaper
                onPicked: results.picked(cell.wallpaper)
                onApplied: results.applied(cell.index)
            }
        }

        EdgeScroll {
            edge: results
        }
    }

    Grid {
        columns: 4
        spacing: 8
        visible: results.first

        Repeater {
            model: results.first ? 8 : 0

            delegate: Rectangle {
                width: results.tileWidth
                height: results.tileHeight
                radius: 14
                color: Theme.raised

                LoadingBar {
                    x: 12
                    width: parent.width - 24
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12
                    label: "Searching"
                }
            }
        }
    }

    LoadingBar {
        id: more

        x: 4
        y: results.gridHeight + 8
        width: parent.width - 8
        label: "Loading more"
        visible: Wallhaven.searching && Wallhaven.results.count > 0
    }

    ErrorLine {
        id: error

        x: 4
        // Beside Try again, centred on it, when the grid stays above.
        y: results.filled ? results.gridHeight + 8 + Math.max(0, (retry.height - height) / 2) : 0
        width: parent.width - 8 - (retry.visible ? retry.width + 12 : 0)
        text: Wallhaven.error
    }

    // A failed next page: Try again asks for it again (the grid's end is
    // already in view, so scrolling would not).
    PillButton {
        id: retry

        anchors.right: parent.right
        y: results.gridHeight + 8
        visible: results.filled && Wallhaven.error !== ""
        small: true
        text: "Try again"
        glyph: Theme.glyph.reload
        focused: results.retryFocused
        onClicked: Wallhaven.loadMore()
    }

    Text {
        id: empty

        x: 12
        width: parent.width - 24
        visible: !Wallhaven.searching && Wallhaven.error === "" && Wallhaven.results.count === 0
        topPadding: 8
        wrapMode: Text.WordWrap
        lineHeight: 1.5
        text: Wallhaven.filters.query !== "" ? "Nothing on Wallhaven matches. Try other words, or fewer filters." : "Nothing on Wallhaven matches these filters. Try fewer of them."
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
