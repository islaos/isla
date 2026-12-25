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
import qs.apps.spotify.browse.results.list
import "../selection.js" as Selection
import "list/list-api.js" as Api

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
    readonly property bool holdArt: bars.dragging

    readonly property var tops: Selection.topsOf(rows)
    readonly property real total: tops[tops.length - 1]
    readonly property string playingUri: Spotify.track ? Spotify.track.uri : ""
    readonly property var queuedUris: (Spotify.queuedByYou || []).map(r => r.uri)
    readonly property bool heroOnly: rows.length > 0 && rows.every(r => r.kind === "hero")
    readonly property alias queue: drag
    // Slots: enough 32 px rows to cover the view and 48 px on each side.
    readonly property int poolSize: Math.ceil((height + 96) / 32) + 1
    readonly property var window: win.window
    readonly property int first: win.first
    readonly property int last: win.last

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

    // A page swap slides the pane in from the side it came from; results of
    // an older query dim to 0.55 until the new ones land.
    function swap(direction) {
        swapper.run(direction);
    }
    function scrollTo(v, snap) {
        Api.scrollTo(pane, scroll, v, snap);
    }
    function ensureVisible(i) {
        Api.ensureVisible(pane, scroll, i);
    }
    // Where Down (or Up) starts with nothing selected: just above the top
    // row in view (below the bottom one).
    function edgeRow(down) {
        return Api.edgeRow(pane, down);
    }
    // The scroll offset now: read on demand, never bound (it moves every frame).
    function offset(): real {
        return scroll.value;
    }
    // The slot showing row i, if it is in view.
    function slotAt(i) {
        return Api.slotAt(pane, content.repeater, i);
    }
    function flashRow(i) {
        Api.flashRow(slotAt(i));
    }
    function isPlaying(row) {
        return Api.isPlaying(row, playingUri, Spotify.contextUri);
    }

    clip: true
    opacity: fade * dim

    Behavior on dim {
        NumberAnimation {
            duration: 160
        }
    }

    onRowsChanged: {
        drag.reset();
        // Only a list that got shorter than the scroll snaps: a page
        // landing under a scroll in flight lets it finish.
        if (scroll.target > Math.max(0, total - height))
            scrollTo(total - height, true);
    }

    ListWindow {
        id: win

        pane: pane
        spring: scroll
        content: content
    }

    QueueDrag {
        id: drag

        rows: pane.rows
        active: pane.reorderable
        onMoveQueued: (from, to) => pane.moveQueued(from, to)
        onRemoveQueued: i => pane.removeQueued(i)
    }

    ListSwap {
        id: swapper

        pane: pane
    }

    Spring {
        id: scroll

        response: 0.36
        dampingFraction: 0.9
        epsilon: 0.2
    }
    HoverHandler {
        onHoveredChanged: if (!hovered)
            pane.pointerLeft()
    }
    MotionPane {}

    // RowWindow sets its y (-scroll) in C++.
    ListContent {
        id: content

        pane: pane
        lifted: drag.dragIndex >= 0
    }

    ListScroll {
        id: bars

        anchors.fill: parent
        pane: pane
        spring: scroll
        shown: content.visible
    }

    ListStates {
        anchors.fill: parent
        pane: pane
    }
}
