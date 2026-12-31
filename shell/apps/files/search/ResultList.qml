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
        text: list.finder.pathMode ? qsTrId("files.resultList.noFolderMatchesThisPath") : (list.finder.query.trim() === "" ? qsTrId("files.resultList.nothingOpenedRecently") : (list.finder.done ? qsTrId("files.resultList.noFilesMatch").arg(list.finder.query) : qsTrId("files.resultList.searching")))
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    EdgeScroll {}
}
