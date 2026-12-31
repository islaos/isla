pragma ComponentBehavior: Bound

// The Tailscale card's exit node choice: None, then every peer that offers itself as one, the one in use selected with a check.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.state
import qs.services.tailscale
import "../words.js" as Words

// HANDOFF pick list rows (ListRow compact, 48 tall, radius 10). A click
// asks tailscaled at once; the loading bar shows under the label until it
// answers, and the check moves when tailscaled's next state says so. An
// offline exit node stays listed, dim, and cannot be picked.
GroupFrame {
    id: group

    // The card's keyboard stop: "exit:" rings None, "exit:<id>" a node.
    property string focusKey
    readonly property string using: Tailscale.exitNode ? Tailscale.exitNode.id : ""

    Caption {
        text: qsTrId("glances.exitNodeGroup.exitNode")
    }

    Item {
        width: parent.width
        height: Tailscale.busy === "exitNode" ? 12 : 0
        visible: height > 0

        LoadingBar {
            x: 12
            y: 4
            width: parent.width - 24
            label: qsTrId("glances.exitNodeGroup.changingExitNode")
        }
    }

    ListRow {
        compact: true
        glyph: Theme.glyph.close
        glyphColor: Theme.inkDim
        title: qsTrId("glances.exitNodeGroup.none")
        sub: qsTrId("glances.exitNodeGroup.trafficGoesOutFromThis")
        selected: group.using === ""
        focused: group.focusKey === "exit:"
        trail: group.using === "" ? Theme.glyph.check : ""
        trailColor: Theme.accent
        onClicked: if (group.using !== "")
            Tailscale.setExitNode("")
    }

    Repeater {
        model: Tailscale.exitNodes

        ListRow {
            required property var modelData

            compact: true
            glyph: Theme.glyph.vpn
            glyphColor: modelData.id === group.using ? Theme.accent : Theme.inkDim
            title: modelData.name
            sub: Words.peerLine(modelData)
            selected: modelData.id === group.using
            focused: group.focusKey === "exit:" + modelData.id
            trail: selected ? Theme.glyph.check : ""
            trailColor: Theme.accent
            enabled: modelData.online || selected
            opacity: enabled ? 1 : 0.34
            onClicked: if (!selected)
                Tailscale.setExitNode(modelData.id)
        }
    }
}
