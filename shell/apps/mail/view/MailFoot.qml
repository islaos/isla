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
            list: [[["J", "K"], "Move"], [["Enter"], "Open"], [["E"], "Archive"], [["S"], "Star"], [["R"], "Reply"], [["/"], "Search"], [["Esc"], "Close"]],
            read: [[["J", "K"], "Next, previous"], [["E"], "Archive"], [["#"], "Delete"], [["R"], "Reply"], [["A"], "Reply all"], [["F"], "Forward"], [["U"], "Back"]],
            compose: [[["Ctrl+Enter"], "Send"], [["Esc"], "Leave the draft"]]
        })

    height: 30

    Text {
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - keys.width - 24
        elide: Text.ElideRight
        text: foot.goPending ? "Go to: I Inbox, S Starred, T Sent, D Drafts, A All mail" : (MailStore.accounts || []).length === 1 ? MailStore.accounts[0].email : ""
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
