// A wrapped dim line of text in MirrorSheet.
import QtQuick
import qs.services.state
import qs.ui

Text {
    width: parent.width
    wrapMode: Text.Wrap
    font.family: Theme.font
    font.pixelSize: Theme.fs(13)
    color: Theme.inkDim
    renderType: Theme.textRendering
}
