// A right aligned text cell of a list row (size or date), tinted for a drop and for selection.
import QtQuick
import qs.services.state

Text {
    required property bool dropHot
    required property bool selected

    anchors.verticalCenter: parent.verticalCenter
    horizontalAlignment: Text.AlignRight
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    color: dropHot ? Theme.inkOnAccent : (selected ? Theme.ink : Theme.inkDim)
    renderType: Theme.textRendering
}
