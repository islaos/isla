// One row of Find's result list: a group header, or a hit with thumbnail, highlighted name, place and date.
import QtQuick
import qs.apps.files
import qs.apps.files.search.parts
import qs.apps.files.widgets
import qs.services.state
import qs.ui.motion
import "search-text.js" as SearchText
import "../../../services/i18n/fill.js" as Fill

Item {
    id: row

    required property var modelData
    required property SearchModel finder
    readonly property bool isHeader: modelData.header !== undefined
    readonly property var hit: modelData.hit || null
    readonly property bool lit: !isHeader && modelData.n === finder.selected
    readonly property bool best: !isHeader && modelData.n === 0 && finder.query.trim() !== "" && !finder.pathMode && hit.lineNo === undefined

    // A click selects the row; the query field should take the keyboard back.
    signal focusRequested

    // The hit's name, with the matched characters lit while searching.
    function nameText(): string {
        if (!hit)
            return "";
        if (finder.pathMode || finder.query.trim() === "")
            return SearchText.escapeHtml(hit.name);
        return SearchText.marked(hit.name, hit.ranges, Theme.accent);
    }

    // The matched line of a content hit, else where the hit lives.
    function detailText(): string {
        if (!hit)
            return "";
        if (hit.lineNo !== undefined)
            return SearchText.markedLine(hit.line || "", finder.query, Theme.accent);
        return SearchText.escapeHtml(finder.place(hit) + (hit.dir && hit.items >= 0 ? ", " + qsTrId("files.resultRow.nItemS", hit.items) : ""));
    }

    height: isHeader ? 30 : (best ? 58 : 44)

    Text {
        visible: row.isHeader
        x: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        text: row.modelData.header || ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Rectangle {
        visible: !row.isHeader
        anchors.fill: parent
        anchors.topMargin: 1
        anchors.bottomMargin: 1
        radius: 14
        color: row.lit ? Theme.selected : (hitMouse.hot ? Theme.hover : "transparent")

        FileThumb {
            id: thumb

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: row.best ? 40 : 30
            height: width
            radius: 6
            entry: row.hit
        }

        ResultRowText {
            anchors.left: thumb.right
            anchors.leftMargin: 12
            anchors.right: date.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            hit: row.hit
            best: row.best
            lit: row.lit
            nameHtml: row.nameText()
            detailHtml: row.detailText()
            placeText: row.hit ? Fill.fill(qsTrId("files.resultRow.edited"), [row.finder.place(row.hit), Files.formatDate(row.hit.mtime)]) : ""
        }

        Text {
            id: date

            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: row.lit ? qsTrId("files.resultRow.open") : (row.hit ? Files.formatDate(row.hit.used || row.hit.mtime) : "")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.lit ? Theme.inkDim : Theme.inkFaint
            renderType: Theme.textRendering
        }

        MotionArea {
            id: hitMouse

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                row.finder.pick(row.modelData.n);
                row.focusRequested();
            }
            onDoubleClicked: row.finder.activate(row.hit, false)
        }
    }
}
