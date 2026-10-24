// A Settings app hint inside a group: a 12 px dim line that wraps, 12 in from the sides with 12 below (concept `.hint`).
import QtQuick
import qs.services.state

Text {
    x: 12
    width: parent ? parent.width - 24 : 0
    visible: text !== ""
    bottomPadding: 12
    wrapMode: Text.WordWrap
    lineHeight: 1.3
    textFormat: Text.PlainText
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    color: Theme.inkDim
    renderType: Theme.textRendering
}
