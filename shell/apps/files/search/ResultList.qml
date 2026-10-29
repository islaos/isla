pragma ComponentBehavior: Bound
// Find's result list: hits under group headers, or a line saying why there are none.
import QtQuick
import qs.services.state
import qs.ui.motion
import qs.ui.scroll

ListView {
    id: list

    required property SearchModel finder

    // A row was clicked; the query field should take the keyboard back.
    signal focusRequested

    clip: true
    model: list.finder.rows
    boundsBehavior: Flickable.StopAtBounds

    delegate: ResultRow {
        finder: list.finder
        width: list.width
        onFocusRequested: list.focusRequested()
    }

    MotionPane {
        parent: list
    }

    Text {
        anchors.centerIn: parent
        visible: list.finder.rows.length === 0
        text: list.finder.pathMode ? "No folder matches this path" : (list.finder.query.trim() === "" ? "Nothing opened recently" : (list.finder.done ? "No files match \u201c" + list.finder.query + "\u201d" : "Searching\u2026"))
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    EdgeScroll {}
}
