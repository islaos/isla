// A centered, wrapping line of the floating camera's notice.
import QtQuick
import qs.services.state

Text {
    width: parent ? parent.width : 0
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    color: Theme.inkDim
    renderType: Theme.textRendering
}
