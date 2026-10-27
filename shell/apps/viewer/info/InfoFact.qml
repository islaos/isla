// One fact in Isla Viewer's Info: an 11 dim label over its 13 bold value, 4 apart, the value wrapped (never elided) in tabular figures.
import QtQuick
import qs.services.state

Column {
    id: fact

    property string label
    property string value

    visible: value !== ""
    spacing: 4

    Accessible.role: Accessible.StaticText
    Accessible.name: label + ": " + value

    Text {
        width: parent.width
        text: fact.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width
        text: fact.value
        textFormat: Text.PlainText
        wrapMode: Text.WrapAnywhere
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
