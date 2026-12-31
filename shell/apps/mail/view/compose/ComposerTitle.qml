// The composer's title line: the reply kind with its icon, and the Cc and Bcc toggle.
import QtQuick
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Item {
    id: root

    // "reply", "replyAll" or "forward".
    property string mode
    // Cc and Bcc are already shown.
    property bool copies: false
    readonly property var titles: ({
            reply: qsTrId("mail.composerTitle.reply"),
            replyAll: qsTrId("mail.composerTitle.replyAll"),
            forward: qsTrId("mail.composerTitle.forward")
        })

    signal copiesRequested

    height: 26

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: root.mode === "forward" ? G.forward : root.mode === "replyAll" ? G.replyAll : G.reply
            size: 15
            color: Theme.inkDim
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.titles[root.mode] || qsTrId("mail.composerTitle.reply")
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
    PillButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.copies
        small: true
        ghost: true
        text: qsTrId("mail.composerTitle.ccAndBcc")
        onClicked: root.copiesRequested()
    }
}
