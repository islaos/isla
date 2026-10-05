pragma ComponentBehavior: Bound
// Browser result pane: the row list with its springing highlight, plus loading and empty states.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// Shows one page: its rows, skeleton rows while it loads, or what went
// wrong. `swap` slides the pane in from the side a page came from.
Item {
    id: pane

    property var rows: []
    property int selected: -1
    property int rowHeight: 46
    // The page on show and its state, for the loading and empty states.
    property var page: null
    property bool loading: false
    property string error: ""
    property int revision: 0
    property string query: ""

    readonly property string playingUri: Spotify.track ? Spotify.track.uri : ""

    signal hovered(int index)
    signal picked(int index)
    signal opened(int index)
    signal endReached

    // Scrolls row `i` into view, with the header right above it if any.
    function positionAt(i) {
        list.positionViewAtIndex(i, ListView.Contain);
        // Headers sit above their first row; keep them in view at the top.
        if (i > 0 && rows[i - 1].kind === "header")
            list.positionViewAtIndex(i - 1, ListView.Contain);
    }

    function swap(direction) {
        swapAnim.stop();
        slide.from = direction * 22;
        swapAnim.start();
    }

    clip: true

    SequentialAnimation {
        id: swapAnim

        ParallelAnimation {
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
                property: "opacity"
                from: 0
                to: 1
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
    }

    Spring {
        id: highlightY

        target: list.currentItem ? list.currentItem.y : 0
        response: 0.3
        dampingFraction: 0.82
    }

    ListView {
        id: list

        anchors.fill: parent
        model: pane.rows
        currentIndex: pane.selected
        highlightFollowsCurrentItem: false
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        visible: pane.rows.length > 0
        onAtYEndChanged: if (atYEnd) pane.endReached()

        Rectangle {
            y: highlightY.value
            z: -1
            width: list.width
            height: pane.rowHeight
            radius: 16
            color: Qt.alpha(Theme.accent, 0.2)
            visible: pane.selected >= 0
        }

        delegate: ResultRow {
            width: list.width
            current: index === pane.selected
            playing: modelData.uri !== undefined && modelData.uri !== "" && (modelData.uri === pane.playingUri || modelData.uri === Spotify.contextUri)
            onHovered: i => pane.hovered(i)
            onPicked: i => pane.picked(i)
            onOpened: i => pane.opened(i)
        }
    }

    SkeletonRows {
        width: parent.width
        rowHeight: pane.rowHeight
        visible: pane.loading && pane.rows.length === 0
    }

    EmptyState {
        x: 14
        y: 10
        width: parent.width - 28
        visible: pane.page !== null && !pane.loading && (pane.error !== "" || pane.rows.length === 0)
        page: pane.page
        error: pane.error
        revision: pane.revision
        query: pane.query
    }
}
