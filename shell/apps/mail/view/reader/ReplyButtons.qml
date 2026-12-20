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
        text: "Reply"
        key: "R"
        onClicked: root.mail.replies.reply("reply")
    }
    PillButton {
        glyph: G.replyAll
        text: "Reply all"
        key: "A"
        onClicked: root.mail.replies.reply("replyAll")
    }
    PillButton {
        glyph: G.forward
        text: "Forward"
        key: "F"
        onClicked: root.mail.replies.reply("forward")
    }
}
