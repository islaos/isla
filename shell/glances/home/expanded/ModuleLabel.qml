// The text of an expanded Home module: 14 px, elided at `limit`.
import QtQuick
import qs.services.state
import qs.ui

Text {
    property bool bold: false
    property real limit: 150

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: Math.min(limit, implicitWidth)
    elide: Text.ElideRight
    font.family: Theme.font
    font.pixelSize: Theme.fs(14)
    font.weight: bold ? Font.Bold : Font.Normal
    color: Theme.ink
    renderType: Theme.textRendering
}
