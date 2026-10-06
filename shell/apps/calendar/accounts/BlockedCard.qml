// The card for an account the admin blocked: its options, and the secret address setup it leads to.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.accounts.blocked
import "accounts.js" as Rules

// The two steps swap like island presentations: the old one dissolves
// out, the new one sharpens in, and the host's shape follows
// implicitHeight.
FocusScope {
    id: card

    property bool shown: false
    property string accountId: ""
    property string step: "options"
    readonly property var account: Rules.byId(CalendarStore.accounts, accountId)
    readonly property Item current: step === "ics" ? ics : options

    signal done

    implicitWidth: 420
    implicitHeight: current.implicitHeight

    onStepChanged: current.forceActiveFocus()

    BlockedOptions {
        id: options

        width: parent.width
        shown: card.shown && card.step === "options"
        focus: card.step === "options"
        account: card.account || ({})
        onIcs: card.step = "ics"
        onDone: card.done()
    }
    IcsSetup {
        id: ics

        width: parent.width
        shown: card.shown && card.step === "ics"
        focus: card.step === "ics"
        accountId: card.accountId
        setup: true
        fromBlocked: true
        onBack: card.step = "options"
        onDone: card.done()
    }
}
