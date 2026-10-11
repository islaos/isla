// One agent in the overview: its project tile, title and workspace, and what it does, asks or ended with.
import QtQuick
import qs.glances.agents.live
import qs.glances.agents.parts
import qs.glances.parts
import qs.services.paseo
import qs.services.state
import qs.ui
import "../live/agents.js" as A

// At least 54 tall, radius 16, the raised fill (higher on hover), 20 in
// per `depth` (an orchestrator's own agents). The 32 px tile, the title
// (14 bold) with the workspace (12 faint) at the right, and a second
// line: the star, the verb and the turn's clock while it runs; what it
// asks while it waits (with Review in Coral); "Finished, ready to
// review" with a check when done; the error when it failed.
Rectangle {
    id: line

    required property var agent
    property int depth: 0
    property string parentTitle: ""
    readonly property string phase: agent.state
    readonly property var prompt: agent.prompts.length > 0 ? agent.prompts[0] : null

    signal review(var prompt)
    signal opened(string agentId)

    width: parent ? parent.width : 0
    height: Math.max(54, text.implicitHeight + 18)
    radius: 16
    color: mouse.containsMouse ? Theme.raisedHigh : Theme.raised
    opacity: phase === "done" ? 0.86 : 1

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: line.phase === "waiting" && line.prompt ? line.review(line.prompt) : line.opened(line.agent.id)
    }

    AgentTile {
        id: tile

        x: 11 + line.depth * 20
        anchors.verticalCenter: parent.verticalCenter
        size: 32
        project: line.agent.project || line.agent.workspace
    }

    Column {
        id: text

        x: tile.x + tile.width + 12
        width: trail.x - x - 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Item {
            width: parent.width
            height: title.implicitHeight

            Label {
                id: title

                width: Math.min(implicitWidth, parent.width - where.implicitWidth - 10)
                elide: Text.ElideRight
                bold: true
                text: line.agent.title
            }
            Label {
                id: where

                anchors.right: parent.right
                anchors.verticalCenter: title.verticalCenter
                width: Math.min(implicitWidth, parent.width * 0.45)
                elide: Text.ElideRight
                size: 12
                color: Theme.inkFaint
                text: line.depth === 0 && line.parentTitle !== "" ? "Started by " + line.parentTitle : line.agent.workspace
            }
        }

        Row {
            width: parent.width
            spacing: 6

            Spark {
                anchors.verticalCenter: parent.verticalCenter
                visible: line.phase === "running"
                size: 11
            }
            Label {
                width: Math.min(implicitWidth, parent.width - (clock.visible ? clock.implicitWidth + 24 : 0))
                elide: Text.ElideRight
                size: 12.5
                color: line.phase === "waiting" ? Theme.attention : line.phase === "failed" ? Theme.danger : line.phase === "running" ? Theme.inkDim : Theme.inkFaint
                text: line.phase === "running" ? (line.agent.verb || "Working") : line.phase === "waiting" ? A.promptLine(line.prompt) : line.phase === "failed" ? (line.agent.error || "Failed") : "Finished, ready to review"
            }
            Label {
                id: clock

                visible: line.phase === "running" && line.agent.startedAt !== null
                size: 12
                tnum: true
                color: Theme.inkFaint
                text: visible ? A.clock(Agents.now - line.agent.startedAt) : ""
            }
        }
    }

    Item {
        id: trail

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: review.visible ? review.width : mark.visible ? 18 : 0
        height: 28

        Rectangle {
            id: review

            visible: line.phase === "waiting"
            width: reviewText.implicitWidth + 24
            height: 28
            radius: 14
            color: Theme.attentionTint

            Label {
                id: reviewText

                anchors.centerIn: parent
                size: 12.5
                bold: true
                color: Theme.attention
                text: "Review"
            }
        }

        Glyph {
            id: mark

            anchors.centerIn: parent
            visible: line.phase === "done" || line.phase === "failed"
            size: 16
            color: line.phase === "failed" ? Theme.danger : Theme.success
            text: line.phase === "failed" ? Theme.glyph.close : Theme.glyph.check
        }
    }
}
