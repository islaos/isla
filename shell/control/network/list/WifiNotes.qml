// The Wi-Fi group's two notes: why the list is empty. Radio off, or on with nothing in range (with a "Scan again" button).
import QtQuick
import Quickshell.Io
import qs.control.states
import qs.services.network
import qs.services.state

// "Scan again" asks NetworkManager for a fresh scan (`nmcli dev wifi
// rescan`); the scanner keeps listening either way, so the list fills as it
// answers.
Column {
    id: notes

    property bool radioOn
    property int count
    property string device

    readonly property bool wired: Networks.wired !== null && Networks.wired.connected

    width: parent ? parent.width : 0

    Text {
        x: 12
        width: parent.width - 24
        visible: !notes.radioOn
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: Math.round(20 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: notes.wired ? qsTrId("control.wifiNotes.wiFiIsOffThe") : qsTrId("control.wifiNotes.wiFiIsOffTurn")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    EmptyNote {
        visible: notes.radioOn && notes.count === 0
        glyph: Theme.glyph.wifiOff
        title: qsTrId("control.wifiNotes.noNetworksInRange")
        body: notes.wired ? qsTrId("control.wifiNotes.wiFiKeepsLookingThe") : qsTrId("control.wifiNotes.wiFiKeepsLookingMove")
        actionText: qsTrId("control.wifiNotes.scanAgain")
        onActed: rescan.running = true
    }

    Process {
        id: rescan

        command: ["nmcli", "dev", "wifi", "rescan"].concat(notes.device !== "" ? ["ifname", notes.device] : [])
    }
}
