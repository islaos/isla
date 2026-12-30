// The kind, title and facts lines of a drilled-in page's hero.
import QtQuick
import qs.ui
import qs.services.state
import "../service/rows/words.js" as Words

Column {
    id: facts

    property var row: ({})

    Text {
        width: parent.width
        elide: Text.ElideRight
        text: Words.of(facts.row, "kindLabel") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        height: 16
        verticalAlignment: Text.AlignVCenter
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width
        elide: Text.ElideRight
        text: Words.of(facts.row, "title") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(20)
        font.weight: Font.Bold
        height: 26
        verticalAlignment: Text.AlignVCenter
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width
        topPadding: 1
        elide: Text.ElideRight
        text: Words.of(facts.row, "facts") // i18n: not text
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        height: 17
        verticalAlignment: Text.AlignVCenter
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
