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
            label: qsTrId("mail.actionBar.backToTheListU")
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
            label: qsTrId("mail.actionBar.archiveE")
            onClicked: bar.mail.triage.remove("archive")
        }
        Action {
            glyph: G.trash
            label: qsTrId("mail.actionBar.delete")
            onClicked: bar.mail.triage.remove("trash")
        }
        Action {
            glyph: G.spam
            label: qsTrId("mail.actionBar.reportSpam")
            onClicked: bar.mail.triage.remove("spam")
        }
        Action {
            glyph: G.markUnread
            label: qsTrId("mail.actionBar.markAsUnreadShiftU")
            onClicked: bar.mail.triage.markUnread()
        }
        Action {
            glyph: bar.starred ? G.star : G.starOutline
            lit: bar.starred
            label: bar.starred ? qsTrId("mail.actionBar.removeStarS") : qsTrId("mail.actionBar.addStarS")
            onClicked: bar.mail.triage.toggleStar()
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Action {
            glyph: G.reply
            label: qsTrId("mail.actionBar.replyR")
            onClicked: bar.mail.replies.reply("reply")
        }
        Action {
            glyph: G.replyAll
            label: qsTrId("mail.actionBar.replyAllA")
            onClicked: bar.mail.replies.reply("replyAll")
        }
        Action {
            glyph: G.forward
            label: qsTrId("mail.actionBar.forwardF")
            onClicked: bar.mail.replies.reply("forward")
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
