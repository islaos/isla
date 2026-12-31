// The app's 30 px foot: the account (or, after g, the boxes its next key opens) and the keys of what is on screen: the list, the reader or the composer.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state

Item {
    id: foot

    required property MailState mail
    property bool goPending: false
    readonly property string mode: mail.draft ? "compose" : mail.reading ? "read" : "list"
    readonly property var hints: ({
            list: [[["J", "K"], qsTrId("mail.mailFoot.move")], [["Enter"], qsTrId("mail.mailFoot.open")], [["E"], qsTrId("mail.mailFoot.archive")], [["S"], qsTrId("mail.mailFoot.star")], [["R"], qsTrId("mail.mailFoot.reply")], [["/"], qsTrId("mail.mailFoot.search")], [["Esc"], qsTrId("mail.mailFoot.close")]] // i18n: not text
            ,
            read: [[["J", "K"], qsTrId("mail.mailFoot.nextPrevious")], [["E"], qsTrId("mail.mailFoot.archive")], [["#"], qsTrId("mail.mailFoot.delete")], [["R"], qsTrId("mail.mailFoot.reply")], [["A"], qsTrId("mail.mailFoot.replyAll")], [["F"], qsTrId("mail.mailFoot.forward")], [["U"], qsTrId("mail.mailFoot.back")]] // i18n: not text
            ,
            compose: [[["Ctrl+Enter"], qsTrId("mail.mailFoot.send")], [["Esc"], qsTrId("mail.mailFoot.leaveTheDraft")]] // i18n: not text
        })

    height: 30

    Text {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - keys.width - 24
        elide: Text.ElideRight
        text: foot.goPending ? qsTrId("mail.mailFoot.goToIInboxS") : (MailStore.accounts || []).length === 1 ? MailStore.accounts[0].email : ""
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: foot.goPending ? Font.Bold : Font.Normal
        color: foot.goPending ? Theme.ink : Theme.inkFaint
        renderType: Theme.textRendering
    }

    Row {
        id: keys

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        Repeater {
            model: foot.hints[foot.mode]

            KeyHint {
                required property var modelData

                keys: modelData[0]
                text: modelData[1]
            }
        }
    }
}
