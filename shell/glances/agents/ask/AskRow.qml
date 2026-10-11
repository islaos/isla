// A waiting prompt in the pill: the Coral star tile, who asks what, the command or question, and Review; its receipt once answered.
import QtQuick
import qs.glances.agents.live
import qs.glances.agents.parts
import qs.glances.notification
import qs.glances.parts
import qs.services.paseo
import qs.services.state
import qs.ui
import "../live/agents.js" as A

// 56 tall (a temporary glance), padding 0 14 0 9, gap 12: the 38 px
// tile with the Coral star, the title (14 bold: "Codex wants to run a
// command") over the command in mono or the question (12.5 dim), and
// the Review chip. No ring: it never leaves by time. Once resolved
// (here or in Paseo) the row shows the receipt until it leaves.
TempRow {
    id: row

    readonly property string requestId: entry && entry.data ? entry.data.requestId : ""
    property var prompt: null
    readonly property var agent: prompt ? Paseo.agent(prompt.agentId) : null
    readonly property var receipt: Agents.receiptOf(requestId)
    readonly property string line: !prompt ? "" : prompt.kind === "question" ? (prompt.questions.length > 0 ? prompt.questions[0].text : "") : prompt.detail || prompt.reason

    function take() {
        const p = Paseo.prompt(requestId);
        if (p)
            prompt = p;
    }

    implicitWidth: Math.min(480, 9 + tile.width + 12 + Math.max(title.implicitWidth, sub.implicitWidth) + 12 + chip.width + 14)
    springSize: true

    Component.onCompleted: take()

    Connections {
        target: Paseo

        function onAgentsChanged() {
            row.take();
        }
    }

    AgentTile {
        id: tile

        x: 9
        anchors.verticalCenter: parent.verticalCenter
        spark: true
        tone: Theme.attention
    }

    Column {
        x: tile.x + tile.width + 12
        width: chip.x - 12 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        opacity: row.receipt ? 0 : 1

        Label {
            id: title

            width: parent.width
            elide: Text.ElideRight
            bold: true
            text: row.prompt ? A.promptTitle(row.prompt, row.agent ? row.agent.providerLabel : "An agent") : ""
        }
        Label {
            id: sub

            width: parent.width
            elide: Text.ElideRight
            size: row.prompt && row.prompt.kind === "command" ? 12 : 12.5
            font.family: row.prompt && row.prompt.kind === "command" ? Theme.mono : Theme.font
            color: Theme.inkDim
            text: row.line
            textFormat: Text.PlainText
        }
    }

    Rectangle {
        id: chip

        x: row.width - 14 - width
        anchors.verticalCenter: parent.verticalCenter
        visible: !row.receipt
        width: chipText.implicitWidth + 24
        height: 28
        radius: 14
        color: Theme.attentionTint

        Label {
            id: chipText

            anchors.centerIn: parent
            size: 12.5
            bold: true
            color: Theme.attention
            text: "Review"
        }
    }

    Row {
        anchors.left: tile.right
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: row.receipt !== null
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: row.receipt && row.receipt.outcome === "denied" ? Theme.attention : Theme.success
            text: row.receipt && row.receipt.outcome === "denied" ? Theme.glyph.close : Theme.glyph.check
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: row.receipt ? row.receipt.text : ""
        }
    }
}
