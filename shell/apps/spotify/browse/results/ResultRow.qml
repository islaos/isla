// One browser item row (track, numbered track, episode, album, artist, playlist, show) in all its states.
import QtQuick
import QtQuick.Effects
import qs.apps.spotify.kit
import qs.apps.spotify.browse.results.kit
import qs.services.state
import qs.ui
import qs.ui.motion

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
    // A recycled slot handing this row another item: no motion carries over.
    property string _key: ""
    property bool _fresh: false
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
        flashAnim.restart();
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

    onRowChanged: {
        const key = row && row.key !== undefined ? String(row.key) : "";
        if (key === _key)
            return;
        _key = key;
        _fresh = true;
        Qt.callLater(() => {
            shiftSpring.snap();
            item._fresh = false;
        });
    }
    Collapse {
        target: item
        collapsing: item.collapsing
    }

    Spring {
        id: shiftSpring

        target: item.shift
        snaps: Theme.reducedMotion || item._fresh
        response: 0.3
        dampingFraction: 0.8
    }

    // The lifted card while dragging: inset 6 px so it stays in the pane.
    RectangularShadow {
        anchors.fill: liftedCard
        visible: item.lifted
        radius: 12
        blur: 24
        offset.y: 10
        color: Theme.shadow
    }
    Rectangle {
        id: liftedCard

        x: 6
        width: parent.width - 12
        height: parent.height
        visible: item.lifted
        radius: 12
        color: Theme.overlay
        border.width: 1
        border.color: Theme.line
    }

    // Shift Enter flash: an accent veil fading out.
    Rectangle {
        id: flashVeil

        anchors.fill: parent
        radius: 12
        color: Theme.accentTint2
        opacity: 0

        NumberAnimation {
            id: flashAnim

            target: flashVeil
            property: "opacity"
            from: 1
            to: 0
            duration: 900
            easing.type: Easing.OutCubic
        }
    }

    MotionArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onMoved: item.hovered(item.index)
        onClicked: item.picked(item.index)
    }

    Item {
        x: 8
        y: 4
        width: 40
        height: 40
        visible: item.row.num !== undefined

        Text {
            anchors.centerIn: parent
            visible: !item.playing
            text: item.row.num !== undefined ? String(item.row.num) : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: item.lit ? Theme.inkDim : Theme.inkFaint
            renderType: Theme.textRendering
        }
        Bars {
            anchors.centerIn: parent
            visible: item.playing
            playing: !item.paused
        }
    }

    RowArt {
        x: 8
        y: 4
        visible: item.row.num === undefined
        image: item.holdArt ? "" : item.row.image || ""
        mosaic: item.holdArt ? [] : item.row.mosaic || []
        round: item.row.round === true
        glyph: item.row.glyph || "note"
        seed: item.row.title || ""
        playing: item.playing
        paused: item.paused
    }

    QueueGrip {
        x: 8
        y: 4
        visible: item.inQueue
        revealed: item.selected
        onMoved: dy => item.dragMoved(dy)
        onDropped: item.dragDropped()
    }

    Column {
        x: 60
        width: trail.x - x - 12
        y: 7
        spacing: 1

        Row {
            width: parent.width
            spacing: 6

            Rectangle {
                id: explicitBadge

                anchors.verticalCenter: parent.verticalCenter
                visible: item.row.explicit === true
                width: 15
                height: 15
                radius: 3
                color: Theme.inkDim

                Text {
                    anchors.centerIn: parent
                    text: "E"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(10)
                    font.weight: Font.Bold
                    color: Theme.sheet
                    renderType: Theme.textRendering
                }
            }
            Text {
                width: parent.width - (explicitBadge.visible ? 21 : 0)
                elide: Text.ElideRight
                text: item.row.title || ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                height: 18
                verticalAlignment: Text.AlignVCenter
                color: item.playing ? Theme.accent : Theme.ink
                renderType: Theme.textRendering
            }
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: item.row.subtitle || ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            height: 16
            verticalAlignment: Text.AlignVCenter
            color: item.lit ? Theme.ink : Theme.inkDim
            renderType: Theme.textRendering
        }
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
