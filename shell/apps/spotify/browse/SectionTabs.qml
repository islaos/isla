// Browser bar under the field: section tabs, type filters while a query is typed, or the drill header; plus the queue hint.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui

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
        { id: "home", label: "Home" },
        { id: "playlists", label: "Playlists" },
        { id: "albums", label: "Albums" },
        { id: "artists", label: "Artists" },
        { id: "liked", label: "Liked" },
        { id: "recent", label: "Recent" },
        { id: "queue", label: "Queue" }
    ]
    readonly property var filters: [
        { id: "all", label: "All" },
        { id: "track", label: "Songs" },
        { id: "artist", label: "Artists" },
        { id: "album", label: "Albums" },
        { id: "playlist", label: "Playlists" },
        { id: "show", label: "Podcasts" }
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
    Row {
        id: hint

        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 9
        spacing: 2
        opacity: bar.queueHint && !bar.countShown && (bar.mode !== "tabs" || tabBar.x + tabBar.implicitWidth + 12 <= hint.x) ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }
        }

        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            small: true
            keys: ["\u21e7", "\u21b5"]
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: " to queue"
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    // After Shift Enter during a search: the queue count, for 2 s.
    Rectangle {
        id: countChip

        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 3
        width: countRow.implicitWidth + 20
        height: 28
        radius: 14
        color: Theme.accentTint
        opacity: bar.countShown ? 1 : 0
        transform: Translate {
            y: bar.countShown ? 0 : 4

            Behavior on y {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: countRow

            x: 9
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 14
                color: Theme.accent
                text: Icons.queue
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Queue"
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.accent
                renderType: Theme.textRendering
            }
            Text {
                id: countText

                anchors.verticalCenter: parent.verticalCenter
                text: String(bar.queueCount)
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.accent
                renderType: Theme.textRendering

                NumberAnimation on scale {
                    id: bump

                    running: false
                    from: 1.35
                    to: 1
                    duration: 360
                    easing.type: Easing.OutBack
                }
            }
        }
    }

    onQueueCountChanged: if (countShown) bump.restart()

    Timer {
        id: countTimer

        interval: 2000
    }
}
