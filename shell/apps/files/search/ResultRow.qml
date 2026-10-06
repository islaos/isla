// One row of Find's result list: a group header, or a hit with thumbnail, highlighted name, place and date.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import "search-text.js" as SearchText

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
        return SearchText.escapeHtml(finder.place(hit) + (hit.dir && hit.items >= 0 ? ", " + hit.items + (hit.items === 1 ? " item" : " items") : ""));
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
        color: row.lit ? Theme.selected : (hitMouse.containsMouse ? Theme.hover : "transparent")

        FileThumb {
            id: thumb

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: row.best ? 40 : 30
            height: width
            radius: 6
            entry: row.hit
        }

        Column {
            anchors.left: thumb.right
            anchors.leftMargin: 12
            anchors.right: date.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            // Demo mode: the name, the place and a content hit's line.
            layer.enabled: row.hit !== null && !Demo.reveals(row.hit.path)
            layer.effect: DemoBlur {}

            Row {
                width: parent.width
                spacing: 10

                Text {
                    id: name

                    width: Math.min(implicitWidth, parent.width * (row.hit && row.hit.lineNo !== undefined ? 0.45 : 0.62))
                    text: row.nameText()
                    textFormat: Text.StyledText
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Text {
                    width: parent.width - name.width - 10
                    anchors.baseline: name.baseline
                    visible: !row.best
                    text: row.detailText()
                    textFormat: Text.StyledText
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: row.lit ? Theme.ink : Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
            Text {
                visible: row.best
                width: parent.width
                text: row.hit ? row.finder.place(row.hit) + ", edited " + Files.formatDate(row.hit.mtime) : ""
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: row.lit ? Theme.ink : Theme.inkDim
                renderType: Theme.textRendering
            }
        }

        Text {
            id: date

            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            text: row.lit ? "Open \u21b5" : (row.hit ? Files.formatDate(row.hit.used || row.hit.mtime) : "")
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: row.lit ? Theme.inkDim : Theme.inkFaint
            renderType: Theme.textRendering
        }

        MouseArea {
            id: hitMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                row.finder.pick(row.modelData.n);
                row.focusRequested();
            }
            onDoubleClicked: row.finder.activate(row.hit, false)
        }
    }
}
