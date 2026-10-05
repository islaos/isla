// One Nerd Font glyph sized by its em box.
import QtQuick
import qs.services.state

// One Nerd Font glyph, sized by its em box so icons line up on a grid.
Text {
    property real size: 15

    font.family: Theme.iconFont
    font.pixelSize: size
    color: Theme.ink
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    renderType: Text.NativeRendering
}
