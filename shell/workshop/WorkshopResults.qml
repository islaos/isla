pragma ComponentBehavior: Bound

// The Workshop page's results: the grid of previews, four across and two rows tall, loading the next page near its end, with its loading, empty and error states.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.services.workshop
import qs.ui.scroll

// Wallhaven's results (4 columns 8 apart, tiles 16:9, two rows in view,
// the next page asked for as the last row comes into view; GridView: only
// the tiles in view and one row past them exist, and each asks for its
// own preview once). A first page on its way shows eight `raised` boxes
// with the loading bar; a next page, the bar under the grid. A failed
// first page says why in the grid's place (no key: the key form above
// says what to do); a failed next page says it under the grid with Try
// again. `selected` is the chosen item's id.
Item {
    id: results

    property string selected: ""
    property int focusIndex: -1
    property bool retryFocused: false
    readonly property bool canRetry: retry.visible

    signal picked(string item)
    signal applied(int index)

    readonly property real tileWidth: Math.floor((width - 24) / 4)
    readonly property real tileHeight: Math.round(tileWidth * 9 / 16)
    readonly property real gridHeight: 2 * tileHeight + 8
    readonly property bool first: Workshop.searching && Workshop.results.count === 0
    readonly property bool filled: Workshop.results.count > 0
    readonly property real foot: more.visible ? 12 : filled && Workshop.error !== "" ? 8 + Math.max(error.height, retry.height) : 0

    function reveal(i) {
        grid.positionViewAtIndex(i, GridView.Contain);
    }

    width: parent ? parent.width : 0
    height: filled || first ? gridHeight + foot : Workshop.error !== "" ? error.height : empty.visible ? empty.height : 0

    GridView {
        id: grid

        width: parent.width + 8
        height: results.gridHeight + 8
        visible: count > 0
        cellWidth: results.tileWidth + 8
        cellHeight: results.tileHeight + 8
        cacheBuffer: cellHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        model: Workshop.results
        onAtYEndChanged: if (atYEnd)
            Workshop.loadMore()

        delegate: Item {
            id: cell

            required property int index
            required property string item
            required property string title
            required property string thumb
            required property bool broken

            width: grid.cellWidth
            height: grid.cellHeight
            Component.onCompleted: Workshop.showTile(index)
            Component.onDestruction: Workshop.dropThumb(item)

            WorkshopTile {
                width: results.tileWidth
                height: results.tileHeight
                thumb: cell.thumb
                broken: cell.broken
                title: cell.title
                subscribed: WorkshopSource.ids[cell.item] === true
                selected: cell.item === results.selected
                focused: results.focusIndex === cell.index
                onPicked: results.picked(cell.item)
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
        visible: Workshop.searching && Workshop.results.count > 0
    }

    ErrorLine {
        id: error

        x: 4
        y: results.filled ? results.gridHeight + 8 + Math.max(0, (retry.height - height) / 2) : 0
        width: parent.width - 8 - (retry.visible ? retry.width + 12 : 0)
        text: Workshop.error
    }

    PillButton {
        id: retry

        anchors.right: parent.right
        y: results.gridHeight + 8
        visible: results.filled && Workshop.error !== ""
        small: true
        text: "Try again"
        glyph: Theme.glyph.reload
        focused: results.retryFocused
        onClicked: Workshop.loadMore()
    }

    Text {
        id: empty

        x: 12
        width: parent.width - 24
        visible: !Workshop.searching && Workshop.failure === "" && Workshop.results.count === 0
        topPadding: 8
        wrapMode: Text.WordWrap
        lineHeight: 1.5
        text: Workshop.query !== "" ? "No Workshop video matches. Try other words." : "The Workshop has no videos to show."
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
