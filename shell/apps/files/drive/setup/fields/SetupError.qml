// Why SetupSheet could not save, in red; hidden while there is nothing to say.
import QtQuick
import qs.services.state
import qs.ui

Text {
    id: line

    visible: line.text !== ""
    wrapMode: Text.Wrap
    font.family: Theme.font
    font.pixelSize: Theme.fs(13)
    color: Theme.danger
    renderType: Theme.textRendering
}
