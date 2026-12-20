// The header of a PickMenu group: an optional glyph, a bold title and a faint sub title.
import QtQuick
import qs.services.state
import qs.ui

Row {
    id: menu

    property var row: ({})

    x: 10
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 4
    spacing: 6

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        visible: (menu.row.glyph || "") !== ""
        text: menu.row.glyph || ""
        size: 13
        color: Theme.inkFaint
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: menu.row.title || ""
        font.family: Theme.font
        font.pointSize: Theme.pt(11.5)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: menu.row.sub || ""
        font.family: Theme.font
        font.pointSize: Theme.pt(11.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
