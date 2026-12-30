pragma ComponentBehavior: Bound

// The middle column: search, the head line, then the list or its state (starting, no account, an account problem, an error, loading, empty).
import QtQuick
import qs.apps.mail
import qs.apps.mail.view.kit
import qs.services.state
import "../boxes/account-state.js" as AccountState
import "../kit/glyphs.js" as G

Item {
    id: pane

    // The view's MailState.
    required property var mail
    property bool wide: false

    readonly property var account: (MailStore.accounts || []).find(a => a.id === MailStore.account) || null
    readonly property var problem: AccountState.of(account)
    readonly property bool empty: (MailStore.threads || []).length === 0
    readonly property string kind: {
        if (!MailStore.available)
            return late.done ? "unavailable" : "loading"; // i18n: not text
        if ((MailStore.accounts || []).length === 0)
            return "noAccount"; // i18n: not text
        if (empty && problem && problem.fix === "accounts")
            return "problem"; // i18n: not text
        if (empty && MailStore.loading)
            return "loading"; // i18n: not text
        if (empty && MailStore.error !== "")
            return "error"; // i18n: not text
        return empty ? "empty" : "list"; // i18n: not text
    }
    readonly property var errors: ({
            offline: qsTr("You're offline. Isla shows this list once Gmail answers."),
            reauth: qsTr("Sign in again in Online Accounts."),
            mailOff: qsTr("Mail is off for this account in Online Accounts."),
            imap: qsTr("Gmail didn't answer."),
            invalid: qsTr("Gmail didn't accept this search.")
        })

    // The helper gets 4 s to start before the column says it isn't running.
    Timer {
        id: late

        property bool done: false

        interval: 4000
        running: !MailStore.available
        onTriggered: done = true
    }

    SearchField {
        id: search

        width: parent.width
        mail: pane.mail
    }

    ListHead {
        id: head

        anchors.top: search.bottom
        anchors.topMargin: 6
        width: parent.width
        visible: pane.kind === "list" || pane.kind === "empty" || pane.kind === "loading" || pane.kind === "error"
    }

    Loader {
        anchors.top: head.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width
        sourceComponent: pane.kind === "list" ? list : pane.kind === "loading" ? loading : notice
    }

    Component {
        id: list

        ThreadList {
            mail: pane.mail
            wide: pane.wide
        }
    }
    Component {
        id: loading

        Skeleton {
            rows: 8
            rowHeight: pane.wide ? 44 : 76
        }
    }
    Component {
        id: notice

        EmptyState {
            readonly property var words: pane.noticeWords()

            glyph: words.glyph
            title: words.title
            text: words.text
            action: words.action || ""
            warn: !!words.warn
            onActivated: words.run()
        }
    }

    // {glyph, title, text, action, run, warn} for the states without rows.
    function noticeWords() {
        const q = (MailStore.view || {}).query || "";
        const k = kind;
        if (k === "unavailable")
            return {
                glyph: G.emailOff,
                title: qsTr("Mail isn't running"),
                text: qsTr("Isla couldn't start its mail helper (isla-mail)."),
                warn: true,
                run: () => {}
            };
        if (k === "noAccount")
            return {
                glyph: G.person,
                title: qsTr("No Google account yet"),
                text: qsTr("Add one in Online Accounts, with Mail turned on."),
                action: qsTr("Open Online Accounts"),
                run: () => MailStore.openAccounts()
            };
        if (k === "problem")
            return {
                glyph: problem.glyph,
                title: problem.title,
                text: problem.text,
                action: problem.fixText,
                warn: true,
                run: () => MailStore.openAccounts()
            };
        if (k === "error")
            return {
                glyph: G.alert,
                title: qsTr("Couldn't load this list"),
                text: errors[MailStore.error] || qsTr("Gmail answered with an error."),
                action: qsTr("Try again"),
                warn: true,
                run: () => MailStore.refresh()
            };
        if (q !== "")
            return {
                glyph: G.magnify,
                title: qsTr("No messages match"),
                text: qsTr("Try other words, or Gmail's search words such as from: or has:attachment."),
                run: () => {}
            };
        return {
            glyph: G.inbox,
            title: qsTr("Nothing in %1").arg(head.title),
            text: qsTr("New mail shows here as it arrives."),
            run: () => {}
        };
    }
}
