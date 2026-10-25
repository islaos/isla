pragma ComponentBehavior: Bound

// Browser result pane: typed rows drawn by a small pool of recycled slots, one springing highlight, springing scroll, the fast-scroll bar and its states.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.apps.spotify.browse.results.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import qs.ui.scroll
import "../selection.js" as Selection

// One list of typed rows (headers 32, heroes 128, card rows 150, notes 84,
// items and placeholders 48). Only the rows in view (and 48 px around)
// exist: a pool of slots, each showing the row of its index modulo the
// pool, so a scroll by one row rebinds one slot and 5,000 rows cost what
// a dozen do. Isla.Scroll's RowWindow (ScrollKit) follows the scroll in
// C++: it moves the content, says which rows are in view and their index
// key, so no binding runs per frame. Rows coming into view that are
// placeholders ask for their page through need(first, last).
//
// One highlight springs between rows (0.3/0.82): accent tint when the
// keyboard moved it, a neutral fill under the pointer. The content scrolls
// on a spring (0.36/0.9) and fades over 18 px at a cut edge. While loading
// it shows skeleton rows, on failure the error state, and with no rows
// `emptyCopy` ({ glyph: an Icons name, title, text }), under the hero when
// the page is only its hero. The fast-scroll bar overlays the right edge.
Item {
    id: pane

    property var rows: []
    // One index key per row for the fast-scroll bubble, or none.
    property var keys: []
    property int selected: -1
    property bool byKeyboard: true
    property bool loading: false
    property string error: ""
    property var emptyCopy: null
    property bool roundSkeleton: false
    // Draws the page's hero row (the browser supplies a DrillHero), and the
    // trailing control of a sortable header (the browser's sort button).
    property Component heroComponent: null
    property Component sortComponent: null
    property bool stale: false
    // Isla's queued rows can be dragged and removed (the Queue page).
    property bool reorderable: false
    // Page swap progress and the stale dim (see swap()).
    property real fade: 1
    property real dim: stale ? 0.55 : 1
    // The fast-scroll bar is dragged: rows hold their art loads.
    readonly property bool holdArt: bar.dragging

    readonly property var tops: Selection.topsOf(rows)
    readonly property real total: tops[tops.length - 1]
    readonly property string playingUri: Spotify.track ? Spotify.track.uri : ""
    readonly property var queuedUris: (Spotify.queuedByYou || []).map(r => r.uri)
    readonly property bool heroOnly: rows.length > 0 && rows.every(r => r.kind === "hero")
    readonly property alias queue: drag
    // Slots: enough 32 px rows to cover the view and 48 px on each side.
    readonly property int poolSize: Math.ceil((height + 96) / 32) + 1
    property var window: null
    readonly property int first: window ? window.first : 0
    readonly property int last: window ? window.last : -1

    signal hovered(int index)
    signal pointerLeft
    signal picked(int index)
    signal opened(int index)
    signal cardPicked(var card)
    signal moveQueued(int from, int to)
    signal removeQueued(int queueIndex)
    signal retry
    // Rows first..last came into view (some may be placeholders).
    signal need(int first, int last)

    // A page swap slides the pane in from the side it came from (22 px,
    // 260 ms); results of an older query dim to 0.55 until the new ones land.
    function swap(direction) {
        swapAnim.stop();
        slide.from = direction * 22;
        swapAnim.start();
    }

    function scrollTo(v, snap) {
        scroll.target = Math.max(0, Math.min(v, total - height));
        if (snap)
            scroll.snap();
    }

    function ensureVisible(i) {
        if (i >= 0 && i < rows.length)
            scrollTo(Selection.scrollFor(rows, tops, i, scroll.target, height));
    }

    // Where Down (or Up) starts with nothing selected: just above the top
    // row in view (below the bottom one), so the keys pick up where the
    // list was scrolled to.
    function edgeRow(down) {
        if (!window || rows.length === 0)
            return -1;
        return down ? window.rowAt(offset() + 1) - 1 : window.rowAt(offset() + height - 1) + 1;
    }

    // The scroll offset now: read on demand, never bound (it moves every frame).
    function offset(): real {
        return scroll.value;
    }

    // The slot showing row i, if it is in view.
    function slotAt(i) {
        const slot = repeater.itemAt(i % poolSize) as ListSlot;
        return slot && slot.index === i ? slot : null;
    }

    function flashRow(i) {
        const slot = slotAt(i);
        if (slot && slot.itemRow)
            slot.itemRow.flash();
    }

    function isPlaying(row) {
        return row.uri !== undefined && row.uri !== "" && playingUri !== "" && (row.uri === playingUri || row.uri === Spotify.contextUri);
    }

    clip: true
    opacity: fade * dim

    Behavior on dim {
        NumberAnimation {
            duration: 160
        }
    }

    Component.onCompleted: window = ScrollKit.window(pane, {
        source: scroll,
        content: content,
        buffer: 48,
        tops: Qt.binding(() => pane.tops),
        keys: Qt.binding(() => pane.keys),
        viewport: Qt.binding(() => pane.height)
    })
    onRowsChanged: {
        drag.reset();
        // Only a list that got shorter than the scroll snaps: a page
        // landing under a scroll in flight lets it finish.
        if (scroll.target > Math.max(0, total - height))
            scrollTo(total - height, true);
        needs.restart();
    }
    onFirstChanged: needs.restart()
    onLastChanged: needs.restart()
    onSelectedChanged: {
        if (selected < 0)
            return;
        highlight.target = tops[selected];
        if (highlightShade.opacity < 0.05)
            highlight.snap();
    }

    // Placeholders ask once the view settles for a moment, so a fast drag
    // through thousands of rows fetches only where it stops.
    Timer {
        id: needs

        interval: 90
        onTriggered: if (pane.last >= pane.first && pane.rows.length > 0)
            pane.need(pane.first, pane.last)
    }

    QueueDrag {
        id: drag

        rows: pane.rows
        active: pane.reorderable
        onMoveQueued: (from, to) => pane.moveQueued(from, to)
        onRemoveQueued: i => pane.removeQueued(i)
    }

    ParallelAnimation {
        id: swapAnim

        NumberAnimation {
            id: slide

            target: pane
            property: "x"
            to: 0
            duration: 260
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: pane
            property: "fade"
            from: 0
            to: 1
            duration: 260
            easing.type: Easing.OutCubic
        }
    }

    Spring {
        id: scroll

        response: 0.36
        dampingFraction: 0.9
        epsilon: 0.2
    }
    Spring {
        id: highlight

        response: 0.3
        dampingFraction: 0.82
        epsilon: 0.1
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (pane.total <= pane.height)
                return;
            const d = event.pixelDelta.y !== 0 ? -event.pixelDelta.y * 2 : -event.angleDelta.y / 120 * 96;
            pane.scrollTo(scroll.target + d);
        }
    }

    HoverHandler {
        onHoveredChanged: if (!hovered) pane.pointerLeft()
    }
    MotionPane {}

    // RowWindow sets its y (-scroll) in C++.
    Item {
        id: content

        width: pane.width
        height: pane.total
        visible: !pane.loading && pane.error === ""

        Rectangle {
            id: highlightShade

            y: highlight.value
            width: parent.width
            height: pane.selected >= 0 && pane.selected < pane.rows.length ? Selection.heightOf(pane.rows[pane.selected]) : 48
            radius: 12
            color: pane.byKeyboard ? Theme.selected : Theme.hover
            opacity: pane.selected >= 0 && drag.dragIndex < 0 ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 140
                }
            }
        }

        Repeater {
            id: repeater

            model: pane.poolSize

            delegate: ListSlot {
                list: pane
            }
        }
    }

    EdgeFades {
        anchors.fill: parent
        shown: content.visible
        atStart: pane.window ? pane.window.atStart : true
        atEnd: pane.window ? pane.window.atEnd : true
    }

    FastScroll {
        id: bar

        anchors.right: parent.right
        height: parent.height
        visible: content.visible && range > 1
        source: scroll
        contentHeight: pane.total
        viewport: pane.height
        key: pane.window ? pane.window.key : ""
        moving: pane.window ? pane.window.moving : false
        onSeek: offset => pane.scrollTo(offset, true)
    }

    SkeletonRows {
        width: parent.width
        visible: pane.loading
        round: pane.roundSkeleton
    }

    EmptyState {
        y: pane.heroOnly ? 128 : 0
        width: parent.width
        height: parent.height - y
        visible: !pane.loading && (pane.error !== "" || (pane.emptyCopy !== null && (pane.rows.length === 0 || pane.heroOnly)))
        tone: pane.error !== "" ? "danger" : ""
        glyph: pane.error !== "" ? Icons.alert : pane.emptyCopy ? Icons[pane.emptyCopy.glyph] : Icons.info
        title: pane.error !== "" ? "Couldn\u2019t load this list" : pane.emptyCopy ? pane.emptyCopy.title : ""
        text: pane.error !== "" ? pane.error : pane.emptyCopy ? pane.emptyCopy.text : ""
        actionText: pane.error !== "" ? "Try again" : ""
        onAction: pane.retry()
    }
}
