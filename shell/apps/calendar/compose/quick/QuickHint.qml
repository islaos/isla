// The line under an empty sentence box that says what it understands.
import QtQuick
import qs.services.state

Text {
    leftPadding: 4
    text: qsTrId("calendar.quickHint.typeATitleADay")
    font.family: Theme.font
    font.pixelSize: Theme.fs(12)
    color: Theme.inkDim
    renderType: Theme.textRendering
}
