// Home's clock: the time in bold 14 with tabular digits, as every form of the pill shows it.
import QtQuick
import qs.services.state
import qs.services.system

Text {
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    text: Clock.time
    font.family: Theme.font
    font.pixelSize: Theme.fs(14)
    font.weight: Font.Bold
    font.features: {
        "tnum": 1
    }
    color: Theme.ink
    renderType: Theme.textRendering
}
