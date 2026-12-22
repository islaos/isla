pragma ComponentBehavior: Bound

// The Mail page's accounts: each Google account Mail reads with its state, and Online Accounts, where they are added, removed and signed in again.
import QtQuick
import qs.apps.mail
import qs.apps.settings.parts
import qs.control.parts
import qs.services.state
import "rules.js" as Rules

// One keyboard stop, the Online Accounts button (`focused`). The rows
// only inform: an account that needs attention says what to do there.
Group {
    id: group

    property bool focused: false

    function press() {
        online.press();
    }

    Caption {
        text: qsTr("Accounts")
    }

    Hint {
        text: !MailStore.available ? qsTr("Mail isn't running yet.") : MailStore.accounts.length === 0 ? qsTr("No Google account yet. Add one in Online Accounts, with Mail turned on.") : ""
    }

    Repeater {
        model: MailStore.accounts

        delegate: ListRow {
            required property var modelData

            hoverable: false
            glyph: Theme.glyph.mail
            glyphColor: modelData.state === "ok" ? Theme.ink : Theme.danger
            title: modelData.email
            sub: Rules.stateLine(modelData)
            subColor: modelData.state === "ok" ? Theme.inkDim : Theme.danger
        }
    }

    Item {
        width: parent.width
        height: online.height + 8

        PillButton {
            id: online

            x: 4
            y: 4
            width: parent.width - 8
            small: true
            text: qsTr("Online Accounts")
            available: MailStore.available
            focused: group.focused
            onClicked: MailStore.openAccounts()
        }
    }
}
