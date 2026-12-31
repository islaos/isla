// The RSVP footer's "Reply as" line: the answering account, the account switch and the more button.
import QtQuick
import "../../../../services/i18n/fill.js" as Fill
import qs.services.state
import qs.apps.calendar.compose.kit
import qs.ui
import "../../compose/glyphs.js" as G

// Who answers: the invited account; a switch when both of mine were invited.
Item {
    id: answer

    required property var host

    visible: answer.host.account !== null && answer.host.account.state === "ok" && (answer.host.ask || answer.host.invited.length > 1)
    width: parent.width
    height: 28

    Glyph {
        id: mark

        anchors.verticalCenter: parent.verticalCenter
        text: answer.host.account ? answer.host.account.glyph : ""
        size: 13
        color: Theme.inkFaint
    }
    Text {
        anchors.left: mark.right
        anchors.leftMargin: 6
        anchors.right: trail.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: Fill.fill(answer.host.ask ? qsTrId("calendar.rsvpAs.replyAs") : qsTrId("calendar.rsvpAs.repliedAs"), ["<font color=\"" + Theme.inkDim + "\">" + (answer.host.account ? answer.host.account.email : "") + "</font>"]) // i18n: not text
        textFormat: Text.StyledText
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    Row {
        id: trail

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        AccountSwitch {
            anchors.verticalCenter: parent.verticalCenter
            visible: answer.host.invited.length > 1
            options: answer.host.invited.map(a => ({
                        id: a.id,
                        label: a.label
                    }))
            value: answer.host.account ? answer.host.account.id : ""
            onPicked: id => answer.host.chosenId = id
        }
        CircleButton {
            id: asMore

            anchors.verticalCenter: parent.verticalCenter
            visible: answer.host.ask
            diameter: 28
            dim: true
            glyph: G.dots
            glyphSize: 15
            label: qsTrId("calendar.rsvpAs.moreReplyOptions")
            onClicked: answer.host.menu(asMore)
        }
    }
}
