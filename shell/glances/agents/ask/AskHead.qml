// A prompt card's head: the Coral star tile, who asks what, the model, and the agent with its workspace.
import QtQuick
import qs.glances.agents.parts
import qs.glances.parts
import qs.services.state
import "../live/agents.js" as A

// 38 px tile, 12 to the text: the title (14 bold, "Codex wants to run a
// command") with the model at the right (12.5 faint), over the agent's
// title (12.5 dim) and its workspace (faint).
Item {
    id: head

    property var prompt: null
    property var agent: null

    implicitHeight: 40

    AgentTile {
        id: tile

        anchors.verticalCenter: parent.verticalCenter
        spark: true
        tone: Theme.attention
    }

    Column {
        x: tile.width + 12
        width: head.width - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Item {
            width: parent.width
            height: title.implicitHeight

            Label {
                id: title

                width: Math.min(implicitWidth, parent.width - model.implicitWidth - 10)
                elide: Text.ElideRight
                bold: true
                text: head.prompt ? A.promptTitle(head.prompt, head.agent ? head.agent.providerLabel : "An agent") : ""
            }
            Label {
                id: model

                anchors.right: parent.right
                anchors.verticalCenter: title.verticalCenter
                size: 12.5
                color: Theme.inkFaint
                text: head.agent ? head.agent.model : ""
            }
        }

        Row {
            width: parent.width
            spacing: 8

            Label {
                width: Math.min(implicitWidth, parent.width * 0.6)
                elide: Text.ElideRight
                size: 12.5
                color: Theme.inkDim
                text: head.agent ? head.agent.title : ""
            }
            Label {
                width: Math.min(implicitWidth, parent.width * 0.4 - 8)
                elide: Text.ElideRight
                size: 12.5
                color: Theme.inkFaint
                text: head.agent ? head.agent.workspace : ""
            }
        }
    }
}
