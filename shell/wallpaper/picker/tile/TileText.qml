// A picker tile's text: 12 bold, one line, elided, plain.
import QtQuick
import qs.services.state

Text {
    elide: Text.ElideRight
    textFormat: Text.PlainText
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    font.weight: Font.Bold
    renderType: Theme.textRendering
}
