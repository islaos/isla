// The pairing card's code: 30 px bold digits in two groups of three, letter spaced and tabular, centred on a rounded fill, read out as a whole.
import QtQuick
import qs.services.state
import "../services/bluetooth/bluetooth.js" as Words

// The concept's code box: 48 tall, radius 16, `fill`, 30 bold with letter
// spacing 0.08 em. Empty once the request is answered.
Rectangle {
    id: code

    property string value

    implicitHeight: 48
    radius: 16
    color: Theme.fill

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTrId("pairing.pairingCode.code").arg(value)

    Text {
        anchors.centerIn: parent
        text: Words.spaced(code.value)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(30)
        font.weight: Font.Bold
        font.letterSpacing: Theme.fs(30) * 0.08
        font.features: {
            "tnum": 1
        }
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
