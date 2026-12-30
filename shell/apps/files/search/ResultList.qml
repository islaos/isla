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
        text: list.finder.pathMode ? qsTr("No folder matches this path") : (list.finder.query.trim() === "" ? qsTr("Nothing opened recently") : (list.finder.done ? qsTr("No files match \u201c%1\u201d").arg(list.finder.query) : qsTr("Searching\u2026")))
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    EdgeScroll {}
}
