pragma ComponentBehavior: Bound

// Browser result pane: typed rows with one springing highlight, springing scroll, edge fades and its states.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import "../selection.js" as Selection

// One list of typed rows (headers 32, heroes 128, card rows 150, notes 84,
// items 48). One highlight springs between rows (0.3/0.82): accent tint
// when the keyboard moved it, a neutral fill under the pointer. The content
// scrolls on a spring (0.36/0.9) and fades over 18 px at a cut edge. While
// loading it shows skeleton rows, on failure the error state, and with no
// rows `emptyCopy` ({ glyph: an Icons name, title, text }), under the hero when the page
// is only its hero. Isla's queued rows drag to reorder and collapse when
// removed; the list reports both and the browser commits them.
Item {
    id: pane

    property var rows: []
    property int selected: -1
    property bool byKeyboard: true
    property bool loading: false
    property string error: ""
    property var emptyCopy: null
    property bool roundSkeleton: false
    // Draws the page's hero row (the browser supplies a DrillHero).
    property Component heroComponent: null
    property bool stale: false
    // Page swap progress and the stale dim (see swap()).
    property real fade: 1
    property real dim: stale ? 0.55 : 1

    readonly property var tops: Selection.topsOf(rows)
    readonly property real total: tops[tops.length - 1]
    readonly property real scrollY: scroll.value
    readonly property string playingUri: Spotify.track ? Spotify.track.uri : ""
    readonly property var queuedUris: (Spotify.queuedByYou || []).map(r => r.uri)
    readonly property var queuedIndexes: rows.map((r, i) => r.inQueue !== undefined ? i : -1).filter(i => i >= 0)
    readonly property bool heroOnly: rows.length > 0 && rows.every(r => r.kind === "hero")

    property int dragIndex: -1
    property real dragDy: 0
    property int removing: -1

    signal hovered(int index)
    signal pointerLeft
    signal picked(int index)
    signal opened(int index)
    signal cardPicked(var card)
    signal moveQueued(int from, int to)
    signal removeQueued(int queueIndex)
    signal retry
    signal endReached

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
        if (scroll.target > total - height - 4 * 48)
            endReached();
    }

    function ensureVisible(i) {
        if (i >= 0 && i < rows.length)
            scrollTo(Selection.scrollFor(rows, tops, i, scroll.target, height));
    }

    function flashRow(i) {
        const slot = repeater.itemAt(i) as ListSlot;
        if (slot && slot.itemRow)
            slot.itemRow.flash();
    }

    // Collapses Isla's queued row at list index i, then reports it.
    function removeAt(i) {
        if (i < 0 || rows[i].inQueue === undefined || removing >= 0)
            return;
        removing = i;
        removeCommit.restart();
    }

    function isPlaying(row) {
        return row.uri !== undefined && row.uri !== "" && playingUri !== "" && (row.uri === playingUri || row.uri === Spotify.contextUri);
    }

    // The slot offset of row i while the queued row at dragIndex is dragged
    // (the others make room) or while a row above it collapses.
    function shiftOf(i) {
        if (removing >= 0)
            return i > removing ? -48 : 0;
        if (dragIndex < 0 || rows[i].inQueue === undefined)
            return 0;
        const from = queuedIndexes.indexOf(dragIndex);
        const at = queuedIndexes.indexOf(i);
        const slot = Math.max(0, Math.min(queuedIndexes.length - 1, Math.round(from + dragDy / 48)));
        const order = queuedIndexes.map((_, j) => j).filter(j => j !== from);
        order.splice(slot, 0, from);
        return (order.indexOf(at) - at) * 48;
    }

    function drop() {
        const from = queuedIndexes.indexOf(dragIndex);
        const slot = Math.max(0, Math.min(queuedIndexes.length - 1, Math.round(from + dragDy / 48)));
        dragIndex = -1;
        dragDy = 0;
        if (slot !== from)
            moveQueued(from, slot);
    }

    clip: true
    opacity: fade * dim

    Behavior on dim {
        NumberAnimation {
            duration: 160
        }
    }

    onRowsChanged: {
        removing = -1;
        dragIndex = -1;
        scrollTo(Math.min(scroll.target, total - height), true);
    }
    onSelectedChanged: {
        if (selected < 0)
            return;
        highlight.target = tops[selected];
        if (highlightShade.opacity < 0.05)
            highlight.snap();
    }

    Timer {
        id: removeCommit

        interval: 200
        onTriggered: {
            if (pane.removing >= 0)
                pane.removeQueued(pane.rows[pane.removing].inQueue);
        }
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

    Item {
        id: content

        width: pane.width
        height: pane.total
        y: -scroll.value
        visible: !pane.loading && pane.error === ""

        Rectangle {
            id: highlightShade

            y: highlight.value
            width: parent.width
            height: pane.selected >= 0 && pane.selected < pane.rows.length ? Selection.heightOf(pane.rows[pane.selected]) : 48
            radius: 12
            color: pane.byKeyboard ? Theme.selected : Theme.hover
            opacity: pane.selected >= 0 && pane.dragIndex < 0 ? 1 : 0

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

            model: pane.rows

            delegate: ListSlot {
                list: pane
            }
        }
    }

    // Cut edges fade into the sheet over 18 px.
    Rectangle {
        width: parent.width
        height: 18
        visible: content.visible && scroll.value > 1
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Theme.sheet
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Theme.sheet, 0)
            }
        }
    }
    Rectangle {
        y: parent.height - height
        width: parent.width
        height: 18
        visible: content.visible && pane.total - scroll.value > pane.height + 1
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Theme.sheet, 0)
            }
            GradientStop {
                position: 1
                color: Theme.sheet
            }
        }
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
