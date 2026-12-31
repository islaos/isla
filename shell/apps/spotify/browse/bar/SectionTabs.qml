// Browser bar under the field: section tabs, type filters while a query is typed, or the drill header; plus the queue hint.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.apps.spotify.browse

// 34 tall. `mode` picks what shows: "tabs" (Home, Playlists, Albums, Artists, Liked, Recent, Queue, with the Queue
// count), "filters" (All, Songs ... while a query is typed; tabs leave up
// 4 px, filters arrive from 4 px below) or "drill" (back, title, kind). At
// the right: "Shift Enter to queue" while the keyboard selects a queueable
// row, or for 2 s after queueing during a search, the queue count chip.
Item {
    id: bar

    property string mode: "tabs"
    property string section: "home"
    property string filter: "all"
    property string drillTitle
    property string drillKind
    property int queueCount: 0
    property bool queueHint: false
    readonly property bool countShown: countTimer.running

    // Shows the queue count chip for 2 s (after Shift Enter during a search).
    function flashCount() {
        countTimer.restart();
    }

    readonly property var tabs: [
        {
            id: "home",
            label: qsTr("Home")
        },
        {
            id: "playlists",
            label: qsTr("Playlists")
        },
        {
            id: "albums",
            label: qsTr("Albums")
        },
        {
            id: "artists",
            label: qsTr("Artists")
        },
        {
            id: "liked",
            label: qsTr("Liked")
        },
        {
            id: "recent",
            label: qsTr("Recent")
        },
        {
            id: "queue",
            label: qsTr("Queue")
        }
    ]
    readonly property var filters: [
        {
            id: "all",
            label: qsTr("All")
        },
        {
            id: "track",
            label: qsTr("Songs")
        },
        {
            id: "artist",
            label: qsTr("Artists")
        },
        {
            id: "album",
            label: qsTr("Albums")
        },
        {
            id: "playlist",
            label: qsTr("Playlists")
        },
        {
            id: "show",
            label: qsTr("Podcasts")
        }
    ]

    signal sectionPicked(string id)
    signal filterPicked(string id)
    signal backClicked

    ChipBar {
        id: tabBar

        x: 12
        y: 3
        items: bar.tabs
        current: bar.section
        active: bar.mode === "tabs"
        badgeId: "queue"
        badge: bar.queueCount
        onPicked: id => bar.sectionPicked(id)
        transform: Translate {
            y: bar.mode === "filters" ? -4 : 0

            Behavior on y {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    ChipBar {
        x: 12
        y: 3
        items: bar.filters
        current: bar.filter
        active: bar.mode === "filters"
        onPicked: id => bar.filterPicked(id)
        transform: Translate {
            y: bar.mode === "filters" ? 0 : 4

            Behavior on y {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    DrillHeader {
        x: 10
        y: 3
        height: 28
        active: bar.mode === "drill"
        title: bar.drillTitle
        kind: bar.drillKind
        onBackClicked: bar.backClicked()
    }

    // The hint, where the bar leaves it room (the seven tabs may not).
    QueueHint {
        id: hint

        shown: bar.queueHint && !bar.countShown && (bar.mode !== "tabs" || tabBar.x + tabBar.implicitWidth + 12 <= hint.x)
    }

    // After Shift Enter during a search: the queue count, for 2 s.
    QueueCountChip {
        id: countChip

        shown: bar.countShown
        count: bar.queueCount
    }

    onQueueCountChanged: if (countShown)
        countChip.bump()

    Timer {
        id: countTimer

        interval: 2000
    }
}
