pragma ComponentBehavior: Bound

// The reader's action bar: Back, then Archive, Delete, Spam, Mark unread and Star, and on the right Reply, Reply all and Forward; each tooltip names its key.
import QtQuick
import qs.services.state
import qs.ui
import "../kit/glyphs.js" as G

Item {
    id: bar

    // The view's MailState.
    required property var mail
    readonly property var thread: mail.loaded ? mail.loaded.thread : null
    readonly property bool starred: !!thread && !!thread.starred

    height: 40

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Action {
            glyph: G.back
            label: "Back to the list (U)"
            available: true
            onClicked: bar.mail.closeReader()
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 18
            color: Theme.line
        }
        Action {
            glyph: G.archive
            label: "Archive (E)"
            onClicked: bar.mail.remove("archive")
        }
        Action {
            glyph: G.trash
            label: "Delete (#)"
            onClicked: bar.mail.remove("trash")
        }
        Action {
            glyph: G.spam
            label: "Report spam (!)"
            onClicked: bar.mail.remove("spam")
        }
        Action {
            glyph: G.markUnread
            label: "Mark as unread (Shift+U)"
            onClicked: bar.mail.markUnread()
        }
        Action {
            glyph: bar.starred ? G.star : G.starOutline
            lit: bar.starred
            label: bar.starred ? "Remove star (S)" : "Add star (S)"
            onClicked: bar.mail.toggleStar()
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Action {
            glyph: G.reply
            label: "Reply (R)"
            onClicked: bar.mail.reply("reply")
        }
        Action {
            glyph: G.replyAll
            label: "Reply all (A)"
            onClicked: bar.mail.reply("replyAll")
        }
        Action {
            glyph: G.forward
            label: "Forward (F)"
            onClicked: bar.mail.reply("forward")
        }
    }

    component Action: CircleButton {
        anchors.verticalCenter: parent.verticalCenter
        diameter: 34
        dim: !lit
        glyphSize: 17
        available: bar.thread !== null
    }
}
