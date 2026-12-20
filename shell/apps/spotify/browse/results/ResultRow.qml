// One browser item row (track, numbered track, episode, album, artist, playlist, show) in all its states.
import QtQuick
import qs.apps.spotify.browse.results.kit
import qs.services.state
import qs.ui
import qs.ui.motion
import qs.apps.spotify.browse.results.row

// 48 tall: art 40 at x 8 (or the track number), title 14 and subtitle 12.5
// at x 60, the trail at the right. The list draws the highlight; the row
// shows what depends on it: the Enter hint (keyboard selection, or the
// pointer on Spotify's queue rows), the queue grip and remove button, the
// playing equalizer. Isla's queued rows also lift while dragged, collapse
// when removed and slide by `shift` to make room.
Item {
    id: item

    property var row: ({})
    property int index: -1
    property bool selected: false
    property bool byKeyboard: false
    property bool playing: false
    property bool paused: false
    property bool queued: false
    property real shift: 0
    property bool lifted: false
    property real dragDy: 0
    property bool collapsing: false
    // While the fast-scroll bar is dragged: the art shows its tile and
    // starts no image load.
    property bool holdArt: false
    property real liftScale: lifted ? 1.02 : 1

    readonly property bool inQueue: row.inQueue !== undefined
    // On the keyboard's selected row (Theme.selected) text moves up a level.
    readonly property bool lit: selected && byKeyboard
    readonly property bool hoverHint: row.play !== null && row.play !== undefined && row.play.skip !== undefined
    readonly property string action: row.action || (row.play ? "Play" : "Open")

    signal hovered(int index)
    signal picked(int index)
    signal opened(int index)
    signal removed
    signal dragMoved(real dy)
    signal dragDropped

    function flash() {
        flashVeil.flash();
    }

    height: 48
    z: lifted ? 3 : 0
    transform: [
        Translate {
            y: item.lifted ? item.dragDy : shiftSpring.value
        },
        Scale {
            origin.x: item.width / 2
            origin.y: item.height / 2
            xScale: item.liftScale
            yScale: item.liftScale
        }
    ]

    Behavior on liftScale {
        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }

    Collapse {
        target: item
        collapsing: item.collapsing
    }

    RowShift {
        id: shiftSpring

        row: item.row
        shift: item.shift
    }

    RowCard {
        lifted: item.lifted
    }
    RowFlash {
        id: flashVeil
    }

    MotionArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onMoved: item.hovered(item.index)
        onClicked: item.picked(item.index)
    }

    RowLead {
        row: item.row
        playing: item.playing
        paused: item.paused
        lit: item.lit
        holdArt: item.holdArt
        inQueue: item.inQueue
        selected: item.selected
        onDragMoved: dy => item.dragMoved(dy)
        onDragDropped: item.dragDropped()
    }

    RowText {
        width: trail.x - x - 12
        row: item.row
        playing: item.playing
        lit: item.lit
    }

    RowTrail {
        id: trail

        anchors.right: parent.right
        // 20, so the trail never sits under the 16 px fast-scroll bar.
        anchors.rightMargin: 20
        height: parent.height
        meta: item.row.meta || ""
        action: item.action
        showHint: item.selected && (item.byKeyboard || item.hoverHint)
        queued: item.queued
        removable: item.inQueue
        openable: item.row.open !== null && item.row.open !== undefined
        selected: item.selected
        lit: item.lit
        revealed: item.selected && !item.lifted
        title: item.row.title || ""
        onOpened: item.opened(item.index)
        onRemoved: item.removed()
    }
}
