// The secret address (ICS) card: the setup form for a blocked account, or the read only status once active.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.accounts.ics
import qs.apps.calendar.accounts.parts
import "accounts.js" as Rules

// Shows the status when the account is in "ics", else (or with `setup`)
// the form. Leaving the form without "Use this address" undoes the
// address it tried, unless the account was already read that way.
// `fromBlocked`: Back emits back() (BlockedCard swaps to its options).
CardFrame {
    id: card

    devName: "ics"

    property string accountId: ""
    property bool setup: false
    property bool fromBlocked: false
    readonly property var account: Rules.byId(CalendarStore.accounts, accountId)
    readonly property bool active: !!account && account.state === "ics" && !setup && !form.tested
    property bool wasIcs: false

    signal back

    function paste(url) {
        form.focusField();
        form.paste(url);
    }

    function abandon() {
        if (form.tested && !wasIcs)
            CalendarStore.clearIcs(accountId);
        form.reset();
    }

    function leave() {
        abandon();
        if (fromBlocked)
            back();
        else if (account && account.state === "ics" || wasIcs) {
            setup = false;
            rise();
        } else
            done();
    }

    function use() {
        if (account && !account.connected)
            CalendarStore.setConnected(accountId, true);
        done();
    }

    function change() {
        wasIcs = true;
        setup = true;
        rise();
        form.focusField();
    }

    Component.onCompleted: wasIcs = !!account && account.state === "ics"
    Keys.onEscapePressed: {
        abandon();
        done();
    }

    IcsActive {
        width: parent.width
        visible: card.active
        account: card.account || ({})
        onChange: card.change()
    }
    IcsForm {
        id: form

        width: parent.width
        visible: !card.active && !!card.account
        account: card.account || ({})
        onUse: card.use()
        onBack: card.leave()
    }
}
