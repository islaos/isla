// Wrapped body copy of the accounts cards (mock .cx-p): 13 px on 18, ink dim by default.
import QtQuick
import qs.services.state

Text {
    property real size: 13
    property real line: 18
    property bool bold: false

    wrapMode: Text.Wrap
    lineHeight: Math.round(line * Theme.text)
    lineHeightMode: Text.FixedHeight
    textFormat: Text.StyledText
    font.family: Theme.font
    font.pointSize: Theme.pt(size)
    font.weight: bold ? Font.Bold : Font.Normal
    color: Theme.inkDim
    linkColor: Theme.ink
    renderType: Theme.textRendering
}
