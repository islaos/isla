// The event description in the detail: plain text, folded at 3 lines with "Show full description" / "Show less".
import QtQuick
import qs.services.state
import "../compose/glyphs.js" as G

InfoLine {
    id: notes

    required property string description
    readonly property string plain: description.replace(/<br\s*\/?>/gi, "\n").replace(/<\/p>/gi, "\n").replace(/<[^>]+>/g, "").replace(/&nbsp;/g, " ").replace(/&amp;/g, "&").trim()
    readonly property bool long: plain.length > 150 || plain.split("\n").length > 4
    property bool open: false

    glyph: G.textLong
    onDescriptionChanged: open = false

    Text {
        width: parent.width
        text: notes.plain
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        maximumLineCount: notes.long && !notes.open ? 3 : 10000
        elide: Text.ElideRight
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        lineHeight: 18
        lineHeightMode: Text.FixedHeight
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        visible: notes.long
        topPadding: -4
        text: notes.open ? qsTrId("calendar.notes.showLess") : qsTrId("calendar.notes.showFullDescription")
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.accent
        renderType: Theme.textRendering

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: notes.open = !notes.open
        }
    }
}
