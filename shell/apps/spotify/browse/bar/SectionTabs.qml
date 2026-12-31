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
            label: qsTrId("spotify.sectionTabs.home")
        },
        {
            id: "playlists",
            label: qsTrId("spotify.sectionTabs.playlists")
        },
        {
            id: "albums",
            label: qsTrId("spotify.sectionTabs.albums")
        },
        {
            id: "artists",
            label: qsTrId("spotify.sectionTabs.artists")
        },
        {
            id: "liked",
            label: qsTrId("spotify.sectionTabs.liked")
        },
        {
            id: "recent",
            label: qsTrId("spotify.sectionTabs.recent")
        },
        {
            id: "queue",
            label: qsTrId("spotify.sectionTabs.queue")
        }
    ]
    readonly property var filters: [
        {
            id: "all",
            label: qsTrId("spotify.sectionTabs.all")
        },
        {
            id: "track",
            label: qsTrId("spotify.sectionTabs.songs")
        },
        {
            id: "artist",
            label: qsTrId("spotify.sectionTabs.artists")
        },
        {
            id: "album",
            label: qsTrId("spotify.sectionTabs.albums")
        },
        {
            id: "playlist",
            label: qsTrId("spotify.sectionTabs.playlists")
        },
        {
            id: "show",
            label: qsTrId("spotify.sectionTabs.podcasts")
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
