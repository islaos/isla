// The connected Wi-Fi network, first in its group: signal glyph and "Connected" in the accent, the information mark, and its details grid when open.
import QtQuick
import qs.control.parts
import qs.services.network
import qs.services.state
import qs.ui

// HANDOFF "Slice 2": a click (or Enter) on the row opens the details
// (DetailsGrid) on the list spring; the row itself never takes the open
// fill (the concept's details sit on the group). `details` is the page's
// NetDetails, refreshed as the grid opens.
Column {
    id: conn

    required property var net
    required property var wifi
    required property var details
    // The hub keys' focused stop: "conn", "forget", "disconnect" or "".
    property string focusKey

    width: parent ? parent.width : 0

    ListRow {
        glyph: Networks.signalGlyph(conn.net)
        glyphColor: Theme.accent
        title: conn.net.name
        sub: qsTrId("control.connectedRow.connected")
        subColor: Theme.accent
        trail: Theme.glyph.information
        focused: conn.focusKey === "conn"
        onClicked: conn.wifi.detailsOpen = !conn.wifi.detailsOpen
    }

    Item {
        width: parent.width
        height: drop.value
        clip: true
        visible: height > 0.5

        Spring {
            id: drop

            target: conn.wifi.detailsOpen ? grid.implicitHeight : 0
            response: 0.3
            dampingFraction: 0.82
            epsilon: 0.5
            window: conn.Window.window
        }

        DetailsGrid {
            id: grid

            width: parent.width
            net: conn.net
            details: conn.details
            focusKey: conn.focusKey
            onForgetRequested: conn.wifi.forget(conn.net)
            onDisconnectRequested: conn.wifi.disconnect(conn.net)
        }
    }
}
