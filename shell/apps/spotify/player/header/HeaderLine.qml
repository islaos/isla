// One elided single line of text in the player header.
import QtQuick
import qs.services.state

Text {
    elide: Text.ElideRight
    font.family: Theme.font
    renderType: Theme.textRendering
    maximumLineCount: 1
}
