// The composer's foot: Send (Ctrl+Enter) and Discard, "Sending" while it goes, or why it was not sent.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Item {
    id: row

    property bool sending: false
    property string error

    signal sendWanted
    signal discardWanted

    implicitHeight: 38

    Row {
        id: buttons

        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        PillButton {
            accent: true
            busy: row.sending
            glyph: G.send
            text: row.sending ? qsTrId("mail.sendRow.sending") : qsTrId("mail.sendRow.send")
            key: "Ctrl+Enter" // i18n: not text
            onClicked: row.sendWanted()
        }
        PillButton {
            ghost: true
            busy: row.sending
            text: qsTrId("mail.sendRow.discard")
            onClicked: row.discardWanted()
        }
    }

    Row {
        anchors.left: buttons.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: row.error !== "" && !row.sending
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: G.alert
            size: 14
            color: Theme.danger
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 20
            text: qsTrId("mail.sendRow.notSent").arg(row.error)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12.5)
            color: Theme.danger
            renderType: Theme.textRendering
        }
    }
}
