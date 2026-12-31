// The Reply, Reply all and Forward buttons at the end of a conversation.
import QtQuick
import qs.apps.mail.view.kit
import "../kit/glyphs.js" as G

Row {
    id: root

    // The view's MailState.
    required property var mail

    spacing: 8
    topPadding: 4

    PillButton {
        glyph: G.reply
        text: qsTrId("mail.replyButtons.reply")
        key: "R"
        onClicked: root.mail.replies.reply("reply")
    }
    PillButton {
        glyph: G.replyAll
        text: qsTrId("mail.replyButtons.replyAll")
        key: "A"
        onClicked: root.mail.replies.reply("replyAll")
    }
    PillButton {
        glyph: G.forward
        text: qsTrId("mail.replyButtons.forward")
        key: "F"
        onClicked: root.mail.replies.reply("forward")
    }
}
