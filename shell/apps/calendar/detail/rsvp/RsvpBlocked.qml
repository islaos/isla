// The RSVP footer when the account cannot answer now: why (reconnect, or read only), with a Reconnect button.
import QtQuick
import qs.services.state
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.ui
import "../../compose/glyphs.js" as G

// Accounts that cannot answer now say why instead of the chips.
Row {
    id: blocked

    required property var host

    visible: blocked.host.account !== null && blocked.host.account.state !== "ok"
    width: parent.width
    height: 30
    spacing: 8

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        text: blocked.host.account && blocked.host.account.state === "reauth" ? G.accountKey : G.lock
        size: 16
        color: Theme.inkFaint
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 24 - (fix.visible ? fix.width + 8 : 0)
        text: !blocked.host.account ? "" : blocked.host.account.state === "reauth" ? qsTrId("calendar.rsvpBlocked.reconnectToReply").arg(blocked.host.account.label) : qsTrId("calendar.rsvpBlocked.readOnlyIcsReplyingNeeds").arg(blocked.host.account.label)
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pointSize: Theme.pt(12.5)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
    PillButton {
        id: fix

        anchors.verticalCenter: parent.verticalCenter
        visible: blocked.host.account !== null && blocked.host.account.state === "reauth"
        small: true
        text: qsTrId("calendar.rsvpBlocked.reconnect")
        onClicked: CalendarStore.openPanel(blocked.host.account.id)
    }
}
