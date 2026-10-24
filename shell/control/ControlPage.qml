// One Control center page's frame: its head, then its groups in a column that scrolls inside the card when it outgrows it.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "Card on the island": padding 16 top, 12 sides and bottom,
// sections 12 apart. The head stays put; the groups under it scroll once
// they pass `view.maxBody` (at most 900, never more than the window
// leaves). A concrete page sets its head (title, sub, glyph, trailing),
// its keyboard `sections` (HubKeys groups, top to bottom) and its groups,
// each revealed `delay` after the page shows, 40 ms apart.
Item {
    id: page

    required property var view
    // The page is the one on screen (its groups reveal on it).
    property bool shown: false
    property string title
    property string sub
    property string glyph: Theme.glyph.tune
    property Component trailing: null
    property var sections: []
    // The card's width on this page: 420, wider for a page that needs it
    // (HANDOFF "Card on the island"; ControlView springs to it).
    property int cardWidth: 420
    default property alias content: column.data

    readonly property var allSections: [view.keys.group("head", head.stops, head.stops, i => head.activate(i))].concat(sections ?? [])
    readonly property real bodyHeight: Math.min(column.implicitHeight, view.maxBody)

    implicitHeight: 16 + head.implicitHeight + 12 + bodyHeight + 12

    function scrollTop() {
        flick.contentY = 0;
    }

    Reveal {
        x: 12
        y: 16
        width: page.width - 24
        height: head.implicitHeight
        shown: page.shown
        delay: 80
        fromScale: 0.96
        transformOrigin: Item.Left

        ControlHead {
            id: head

            width: parent.width
            glyph: page.glyph
            title: page.title
            sub: page.sub
            back: page.view.canGoBack
            backLabel: page.view.backLabel
            trailing: page.trailing
            focusIndex: page.view.keys.indexIn("head")
            onBackRequested: page.view.back()
        }
    }

    Flickable {
        id: flick

        x: 12
        y: 16 + head.implicitHeight + 12
        width: page.width - 24
        height: page.bodyHeight
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: true

        Column {
            id: column

            width: flick.width
            spacing: 12
        }
    }
}
