// Small bold heading over one section of the print sheet (Printer, Options, Files, Jobs).
import QtQuick
import qs.services.state

Text {
    property string title

    text: title
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    font.weight: Font.Bold
    color: Theme.inkFaint
    renderType: Theme.textRendering
}
