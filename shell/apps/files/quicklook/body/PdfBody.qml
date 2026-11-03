pragma ComponentBehavior: Bound
// Quick Look's body for PDFs: the pages through QtQuick.Pdf, two side by side when there is room.
import QtQuick
import QtQuick.Pdf
import qs.services.state
import qs.ui.scroll

Item {
    id: pdfBody

    required property var file
    required property string meta
    // The PDF's file:// URL (in Drive, its copy in memory).
    required property string source

    readonly property bool scrollable: pages.contentHeight > pages.height
    readonly property size pageSize: doc.pageCount > 0 ? doc.pagePointSize(0) : Qt.size(595, 842)
    // Two portrait pages side by side when there is room, like a
    // spread; one otherwise.
    readonly property int columns: pageSize.width < pageSize.height && width >= 520 ? 2 : 1

    // The page count for the header's meta, as text.
    signal detailLearned(string detail)

    function scroll(direction) {
        const max = Math.max(0, pages.contentHeight - pages.height);
        pages.contentY = Math.max(0, Math.min(max, pages.contentY + direction * pages.height * 0.9));
    }

    PdfDocument {
        id: doc

        source: pdfBody.source
        onPageCountChanged: pdfBody.detailLearned(doc.pageCount === 1 ? "1 page" : doc.pageCount + " pages")
    }

    GridView {
        id: pages

        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        visible: doc.pageCount > 0
        model: doc.pageCount
        cellWidth: width / pdfBody.columns
        cellHeight: Math.round((cellWidth - 24) * pdfBody.pageSize.height / Math.max(1, pdfBody.pageSize.width)) + 24
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        cacheBuffer: cellHeight

        delegate: Item {
            id: pageCell

            required property int index

            width: pages.cellWidth
            height: pages.cellHeight

            // The paper stays white in both modes (the page's own color),
            // set off the body by a hairline ring just outside it.
            Rectangle {
                anchors.centerIn: page
                width: page.paintedWidth + 2
                height: page.paintedHeight + 2
                color: "#ffffff"
                border.width: 1
                border.color: Theme.line
            }

            PdfPageImage {
                id: page

                anchors.fill: parent
                anchors.margins: 12
                document: doc
                currentFrame: pageCell.index
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                sourceSize.width: Math.round(width * 1.5)
            }
        }

        EdgeScroll {}
    }

    Loader {
        anchors.fill: parent
        active: doc.status === PdfDocument.Error

        sourceComponent: GlyphCard {
            file: pdfBody.file
            meta: pdfBody.meta
            note: "This PDF can't be opened"
        }
    }
}
