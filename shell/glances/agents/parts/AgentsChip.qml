// The pill's agents chip at rest: the star and how many agents run, Coral with a dot and the count while one waits.
import QtQuick
import qs.glances.agents.live
import qs.services.state

// Beside the clock in Home's rest form while Paseo agents run or wait
// (the redesign prototype's rest pill): an 18 px tinted disc with the
// star, then the running count, or a 7 px Coral dot and the waiting
// count when any agent waits for an answer.
Row {
    id: chip

    readonly property bool waiting: Agents.counts.waiting > 0

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    spacing: 6

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 9
        color: chip.waiting ? Theme.attentionTint : Theme.accentTint

        Spark {
            anchors.centerIn: parent
            size: 12
            color: chip.waiting ? Theme.attention : Theme.accent
            active: Agents.counts.running > 0
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        visible: chip.waiting
        width: 7
        height: 7
        radius: 3.5
        color: Theme.attention
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: chip.waiting ? Agents.counts.waiting : Agents.counts.running
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
        color: chip.waiting ? Theme.attention : Theme.inkDim
        renderType: Theme.textRendering
    }
}
