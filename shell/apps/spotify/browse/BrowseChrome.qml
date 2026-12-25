pragma ComponentBehavior: Bound
// What the browser shows: the search field, the bar (tabs, type filters or the drill header) and the result list, each revealed in turn.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.browse.nav
import qs.apps.spotify.browse.results
import qs.ui
import "nav/pages.js" as Pages
import qs.apps.spotify.browse.bar

// The field (52), the bar (34) and the 564 x 288 list pane at (8, 92); the
// Browser owns the state and the pages, this only draws them and hands
// back what was picked.
Item {
    id: chrome

    required property Browser browser
    required property PageStack pages
    property bool busy: false
    property Component sortComponent: null

    readonly property alias field: field
    readonly property alias tabs: tabs
    readonly property alias results: results

    Reveal {
        shown: chrome.browser.shown
        delay: 40
        width: parent.width
        height: 52
        fromScale: 0.97

        SearchField {
            id: field

            anchors.fill: parent
            keyHandler: chrome.browser.keyHandler
            busy: chrome.busy
        }
    }

    Reveal {
        shown: chrome.browser.shown
        delay: 80
        y: 52
        width: parent.width
        height: 34
        fromScale: 0.98

        SectionTabs {
            id: tabs

            readonly property var page: chrome.browser.page
            readonly property var rows: chrome.browser.rows

            anchors.fill: parent
            mode: chrome.browser.depth > 1 ? "drill" : chrome.browser.query !== "" ? "filters" : "tabs"
            section: chrome.browser.section
            filter: chrome.browser.filter
            drillTitle: !page ? "" : page.title || (rows.length > 0 && rows[0].kind === "hero" ? rows[0].title : "")
            drillKind: page ? page.kindLabel : ""
            queueCount: Spotify.queuedByYou.length
            queueHint: chrome.browser.byKeyboard && chrome.browser.selectedRow !== null && chrome.browser.selectedRow.queueable === true
            onSectionPicked: id => chrome.browser.setSection(id)
            onFilterPicked: id => chrome.browser.setFilter(id)
            onBackClicked: chrome.browser.back()
        }
    }

    Reveal {
        shown: chrome.browser.shown
        delay: 110
        x: 8
        y: 92
        width: 564
        height: 288
        fromScale: 0.98
        transformOrigin: Item.Top

        ResultList {
            id: results

            width: parent.width
            height: parent.height
            rows: chrome.browser.rows
            keys: chrome.browser.keys
            selected: chrome.browser.selected
            byKeyboard: chrome.browser.byKeyboard
            stale: chrome.busy && chrome.browser.query !== ""
            loading: chrome.pages.loading && chrome.browser.rows.length === 0
            error: chrome.pages.error
            reorderable: chrome.browser.page !== null && chrome.browser.page.kind === "queue"
            roundSkeleton: chrome.browser.page !== null && (chrome.browser.page.kind === "artist" || chrome.browser.page.kind === "artists")
            emptyCopy: Pages.emptyOf(chrome.browser.page, chrome.browser.query)
            sortComponent: chrome.sortComponent
            heroComponent: Component {
                DrillHero {
                    row: chrome.browser.rows.length > 0 ? chrome.browser.rows[0] : ({})
                    sortComponent: chrome.sortComponent
                    onPlayed: chrome.browser.played()
                }
            }
            onHovered: i => chrome.browser.select(i, false)
            onPointerLeft: if (!chrome.browser.byKeyboard)
                chrome.browser.selected = -1
            onPicked: i => chrome.browser.activate(i)
            onOpened: i => chrome.browser.open(i)
            onCardPicked: card => chrome.browser.pickCard(card)
            onRetry: chrome.browser.retry()
            onNeed: (first, last) => chrome.pages.ensure(first, last)
            onMoveQueued: (from, to) => Spotify.queueMove(from, to - from)
            onRemoveQueued: i => Spotify.queueRemove(i)
            // A scroll or a selection that stays a second is worth saving.
            onFirstChanged: saveSoon.restart()
            onSelectedChanged: saveSoon.restart()
        }
    }

    Timer {
        id: saveSoon

        interval: 1000
        onTriggered: chrome.browser.placeMoved()
    }
}
