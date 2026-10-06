// A labeled print option row: the label in a fixed column, the control after it.
import QtQuick
import qs.services.state

Item {
    id: option

    property string label
    default property alias control: holder.data

    width: parent ? parent.width : 0
    height: Math.max(30, holder.childrenRect.height)

    Text {
        width: 100
        height: 30
        verticalAlignment: Text.AlignVCenter
        text: option.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Item {
        id: holder

        x: 110
        width: parent.width - 110
        height: childrenRect.height
    }
}
