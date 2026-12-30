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
            list: [[["J", "K"], qsTr("Move")], [["Enter"], qsTr("Open")], [["E"], qsTr("Archive")], [["S"], qsTr("Star")], [["R"], qsTr("Reply")], [["/"], qsTr("Search")], [["Esc"], qsTr("Close")]] // i18n: not text
            ,
            read: [[["J", "K"], qsTr("Next, previous")], [["E"], qsTr("Archive")], [["#"], qsTr("Delete")], [["R"], qsTr("Reply")], [["A"], qsTr("Reply all")], [["F"], qsTr("Forward")], [["U"], qsTr("Back")]] // i18n: not text
            ,
            compose: [[["Ctrl+Enter"], qsTr("Send")], [["Esc"], qsTr("Leave the draft")]] // i18n: not text
        })

    height: 30

    Text {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - keys.width - 24
        elide: Text.ElideRight
        text: foot.goPending ? qsTr("Go to: I Inbox, S Starred, T Sent, D Drafts, A All mail") : (MailStore.accounts || []).length === 1 ? MailStore.accounts[0].email : ""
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
