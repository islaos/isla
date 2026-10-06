// A section label on the notifications screen ("Pendentes", "Anteriores"), revealed with the rest.
import QtQuick
import qs.services.state
import qs.ui

// 12 bold ink faint, 14 in and 4 down (gestures mock `.x-psec`). Hidden,
// it leaves the column once its fade ends.
Reveal {
    id: section

    property string text

    width: parent ? parent.width : 0
    height: 4 + label.implicitHeight
    fromScale: 0.97
    transformOrigin: Item.Left

    Text {
        id: label

        x: 14
        y: 4
        text: section.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
