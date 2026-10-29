// The current account's problem at the box pane's foot (sign in again, mail off, offline, error) with its fix; as a rail, one alert button.
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state
import qs.ui
import "account-state.js" as AccountState

Rectangle {
    id: note

    property bool rail: false
    readonly property var account: (MailStore.accounts || []).find(a => a.id === MailStore.account) || null
    readonly property var problem: AccountState.of(account)
    // Only Online Accounts can fix it: red; offline and errors pass by themselves.
    readonly property bool urgent: !!problem && problem.fix === "accounts"

    function fix() {
        if (problem.fix === "accounts")
            MailStore.openAccounts();
        else
            MailStore.refresh();
    }

    visible: problem !== null
    height: visible ? (rail ? 38 : column.implicitHeight + 24) : 0
    radius: rail ? 19 : 16
    color: rail ? Qt.alpha(Theme.fill, 0) : urgent ? Theme.dangerTint : Theme.fill

    CircleButton {
        anchors.centerIn: parent
        visible: note.rail
        diameter: 36
        quiet: true
        glyph: note.problem ? note.problem.glyph : ""
        glyphSize: 17
        label: note.problem ? note.problem.title + ": " + note.problem.fixText : ""
        onClicked: note.fix()
    }

    Column {
        id: column

        x: 12
        y: 12
        width: parent.width - 24
        visible: !note.rail
        spacing: 6

        Row {
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: note.problem ? note.problem.glyph : ""
                size: 15
                color: note.urgent ? Theme.danger : Theme.inkDim
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: note.problem ? note.problem.title : ""
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
        }
        Text {
            width: parent.width
            text: note.problem ? note.problem.text : ""
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        PillButton {
            small: true
            text: note.problem ? note.problem.fixText : ""
            onClicked: note.fix()
        }
    }
}
