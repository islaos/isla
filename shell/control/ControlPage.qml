// One Control center page's frame: its head, then its groups in a column that scrolls inside the card when it outgrows it; in the Settings app, the groups alone.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.scroll

// HANDOFF "Card on the island": padding 16 top, 12 sides and bottom,
// sections 12 apart. The head stays put; the groups under it scroll once
// they pass `view.maxBody` (at most 900, never more than the window
// leaves). A concrete page sets its head (title, sub, glyph, trailing),
// its keyboard `sections` (HubKeys groups, top to bottom) and its groups,
// each revealed `delay` after the page shows, 40 ms apart.
// Hosted by the Settings app (`view.embedded`, HANDOFF "Slice 15") the
// page has no head (the app's heading names it) and no frame: its groups
// fill its width, and the app's main area scrolls them.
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

    readonly property bool embedded: view.embedded === true
    readonly property var allSections: (embedded ? [] : [view.keys.group("head", head.stops, head.stops, i => head.activate(i))]).concat(sections ?? [])
    readonly property real bodyHeight: embedded ? column.implicitHeight : Math.min(column.implicitHeight, view.maxBody)

    implicitHeight: embedded ? bodyHeight : 16 + head.implicitHeight + 12 + bodyHeight + 12
    // The keys again, at `section`'s stop `at` (a field hands them back).
    function backToKeys(section, at) {
        view.keys.on = true;
        view.keys.sectionName = section;
        view.keys.index = at;
        view.keys.forceActiveFocus();
    }

    function scrollTop() {
        flick.contentY = 0;
    }

    Reveal {
        x: 12
        y: 16
        width: page.width - 24
        height: head.implicitHeight
        // Embedded it never reveals (Reveal keeps it invisible at 0).
        shown: page.shown && !page.embedded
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
            trailing: page.embedded ? null : page.trailing
            focusIndex: page.view.keys.indexIn("head")
            onBackRequested: page.view.back()
        }
    }

    // Embedded it never scrolls itself (so a focus ring scrolls the app's
    // own Flickable, the first interactive one above it).
    Flickable {
        id: flick

        x: page.embedded ? 0 : 12
        y: page.embedded ? 0 : 16 + head.implicitHeight + 12
        width: page.width - (page.embedded ? 0 : 24)
        height: page.bodyHeight
        contentWidth: width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: !page.embedded && contentHeight > height
        clip: !page.embedded

        Column {
            id: column

            width: flick.width
            spacing: 12
        }

        EdgeScroll {}
    }
}
