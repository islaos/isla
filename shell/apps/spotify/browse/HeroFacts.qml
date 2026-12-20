// The kind, title and facts lines of a drilled-in page's hero.
import QtQuick
import qs.ui
import qs.services.state

Column {
    id: facts

    property var row: ({})

    Text {
        width: parent.width
        elide: Text.ElideRight
        text: facts.row.kindLabel || ""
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
        text: facts.row.title || ""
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
        text: facts.row.facts || ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        height: 17
        verticalAlignment: Text.AlignVCenter
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
