pragma ComponentBehavior: Bound

// One recycled slot of the browser list: shows the row whose index matches it in the pool, at that row's top, drawn by kind.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.results.kit
import qs.services.state
import "../selection.js" as Selection
import "../../service/rows/words.js" as Words

// Slot k of a pool of N shows the row i in [first, first + N) with
// i = k (mod N): when the window moves by a row, one slot changes rows.
// Kinds: header (a sortable one ends in the list's sort control), item
// rows, placeholders (bone), cards, notes and the hero.
Item {
    id: slot

    required property int index
    required property ResultList list

    readonly property int pool: list.poolSize
    readonly property int row: list.first + ((slot.index - list.first) % pool + pool) % pool
    // Every slot keeps a row while the list has one for it, in view or not,
    // so slots never empty and refill as the window moves.
    readonly property var modelData: row < list.rows.length ? list.rows[row] : null
    readonly property ResultRow itemRow: itemLoader.item as ResultRow
    readonly property string kind: modelData ? modelData.kind : ""

    y: list.tops[row] !== undefined ? list.tops[row] : 0
    width: list.width
    height: modelData ? Selection.heightOf(modelData) : 0
    visible: modelData !== null
    z: itemRow && itemRow.lifted ? 3 : kind === "header" ? 2 : 0

    // Section header: 700 12/16 ink dim on the art's left edge, a note or
    // the sort control at the right.
    Loader {
        anchors.fill: parent
        active: slot.kind === "header"

        sourceComponent: SectionHeader {
            info: slot.modelData
            list: slot.list
        }
    }

    // An item row, once made, stays: the slot only hides it under a
    // placeholder, so a fast drag between loaded and unloaded rows makes
    // and drops nothing.
    readonly property bool isItem: kind !== "" && kind !== "bone" && Selection.selectable([modelData], 0)
    property bool _madeItem: false
    onIsItemChanged: if (isItem)
        _madeItem = true

    Loader {
        id: itemLoader

        anchors.fill: parent
        active: slot.isItem || slot._madeItem
        visible: slot.isItem

        sourceComponent: ResultRow {
            readonly property var shown: slot.isItem ? slot.modelData : ({})

            row: shown
            index: slot.row
            selected: slot.isItem && slot.list.selected === slot.row
            byKeyboard: slot.list.byKeyboard
            holdArt: slot.list.holdArt
            playing: slot.isItem && slot.list.isPlaying(shown)
            paused: !Spotify.isPlaying
            queued: slot.isItem && shown.inQueue === undefined && slot.list.queuedUris.indexOf(shown.uri) >= 0
            shift: slot.list.queue.shiftOf(slot.row)
            lifted: slot.list.queue.dragIndex === slot.row
            dragDy: slot.list.queue.dragDy
            collapsing: slot.list.queue.removing === slot.row
            onHovered: i => slot.list.hovered(i)
            onPicked: i => slot.list.picked(i)
            onOpened: i => slot.list.opened(i)
            onRemoved: slot.list.queue.removeAt(slot.row)
            onDragMoved: dy => slot.list.queue.moved(slot.row, dy)
            onDragDropped: slot.list.queue.drop()
        }
    }

    BoneRow {
        width: parent.width
        index: slot.row
        visible: slot.kind === "bone"
    }

    Loader {
        anchors.fill: parent
        active: slot.kind === "cards"

        sourceComponent: CardsRow {
            items: slot.modelData.items || []
            onPicked: card => slot.list.cardPicked(card)
        }
    }

    Loader {
        anchors.fill: parent
        active: slot.kind === "note"

        sourceComponent: NoteRow {
            glyph: slot.modelData.glyph || "info"
            title: Words.of(slot.modelData, "title") // i18n: not text
            text: Words.of(slot.modelData, "text") // i18n: not text
        }
    }

    Loader {
        anchors.fill: parent
        active: slot.kind === "hero"
        sourceComponent: slot.list.heroComponent
    }
}
