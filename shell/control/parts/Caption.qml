// A section label inside a Control center group ("Output", "App volumes"): 12 bold dim, 16 above (8 when first), 12 in, 8 below.
import QtQuick
import qs.services.state

Item {
    id: caption

    property string text
    property bool first: true

    width: parent ? parent.width : 0
    implicitHeight: (first ? 8 : 16) + label.implicitHeight + 8

    Text {
        id: label

        x: 12
        y: caption.first ? 8 : 16
        width: caption.width - 24
        elide: Text.ElideRight
        text: caption.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
