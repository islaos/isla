// One raised block of the System card (a tile, the network, temperatures and processes groups): radius 22 on `raised`, content inside its padding.
import QtQuick
import qs.services.state

// The content goes in `body`, a box inset by the paddings whose height is
// the content's own (childrenRect); the block's height follows it.
Rectangle {
    id: block

    property real topPadding: 14
    property real sidePadding: 16
    property real bottomPadding: 16
    default property alias content: body.data

    implicitHeight: topPadding + body.height + bottomPadding
    radius: 22
    color: Theme.raised

    Item {
        id: body

        x: block.sidePadding
        y: block.topPadding
        width: block.width - 2 * block.sidePadding
        height: childrenRect.height
    }
}
