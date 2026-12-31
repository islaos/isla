pragma ComponentBehavior: Bound

// The Tailscale card's peers: online first, at most six rows tall and scrolling past that, or a line when the tailnet has nobody else.
import QtQuick
import qs.control.parts
import qs.services.state
import qs.services.tailscale
import qs.ui.scroll

// The label reads how many are online ("Peers, 4 of 10 online"). The list
// keeps its height while peers come and go within six rows, so the card
// moves only when the count crosses that.
GroupFrame {
    id: group

    readonly property int lines: Math.min(Tailscale.peers.length, 6)

    Caption {
        text: Tailscale.peers.length === 0 ? qsTrId("glances.peerGroup.peers") : qsTrId("glances.peerGroup.peersOfOnline").arg(Tailscale.online).arg(Tailscale.peers.length)
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: Tailscale.peers.length === 0
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        text: qsTrId("glances.peerGroup.noOtherDevicesInThis")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        lineHeight: 1.5
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    ListView {
        width: parent.width
        height: group.lines * 40
        visible: group.lines > 0
        clip: true
        interactive: Tailscale.peers.length > 6
        boundsBehavior: Flickable.StopAtBounds
        model: Tailscale.peers

        delegate: PeerRow {
            required property var modelData

            width: ListView.view.width
            peer: modelData
        }

        EdgeScroll {}
    }
}
