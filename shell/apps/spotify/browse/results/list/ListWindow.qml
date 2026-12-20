// The rows in view of the result pane (Isla.Scroll's RowWindow) and the requests for the pages of placeholders in it.
import QtQuick
import qs.ui.scroll
import qs.apps.spotify.browse.results

QtObject {
    id: win

    required property ResultList pane
    required property var spring
    required property Item content
    property var window: null
    readonly property var rows: pane.rows
    readonly property int first: window ? window.first : 0
    readonly property int last: window ? window.last : -1

    Component.onCompleted: window = ScrollKit.window(pane, {
        source: spring,
        content: content,
        buffer: 48,
        tops: Qt.binding(() => win.pane.tops),
        keys: Qt.binding(() => win.pane.keys),
        viewport: Qt.binding(() => win.pane.height)
    })
    onRowsChanged: needs.restart()
    onFirstChanged: needs.restart()
    onLastChanged: needs.restart()

    // Placeholders ask once the view settles for a moment, so a fast drag
    // through thousands of rows fetches only where it stops.
    property Timer needs: Timer {
        interval: 90
        onTriggered: if (win.last >= win.first && win.rows.length > 0)
            win.pane.need(win.first, win.last)
    }
}
