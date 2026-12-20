// The Settings app's section heading: the title (24 bold) over its one-line sub, revealed like Calendar's frame.
import QtQuick
import qs.services.state
import qs.ui

// `reserved` is the room kept free on the right (for AlsoInControl).
Reveal {
    id: heading

    property string title
    property string sub
    property real reserved: 0

    height: 49
    delay: 80
    fromScale: 0.97
    transformOrigin: Item.Left

    Text {
        width: parent.width - heading.reserved
        height: 30
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: heading.title
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(24)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    Text {
        y: 32
        width: parent.width - heading.reserved
        elide: Text.ElideRight
        text: heading.sub
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
