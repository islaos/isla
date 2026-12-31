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
            offline: qsTrId("mail.listPane.youreOfflineIslaShowsThis"),
            reauth: qsTrId("mail.listPane.signInAgainInOnline"),
            mailOff: qsTrId("mail.listPane.mailIsOffForThis"),
            imap: qsTrId("mail.listPane.gmailDidntAnswer"),
            invalid: qsTrId("mail.listPane.gmailDidntAcceptThisSearch")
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
                title: qsTrId("mail.listPane.mailIsntRunning"),
                text: qsTrId("mail.listPane.islaCouldntStartItsMail"),
                warn: true,
                run: () => {}
            };
        if (k === "noAccount")
            return {
                glyph: G.person,
                title: qsTrId("mail.listPane.noGoogleAccountYet"),
                text: qsTrId("mail.listPane.addOneInOnlineAccounts"),
                action: qsTrId("mail.listPane.openOnlineAccounts"),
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
                title: qsTrId("mail.listPane.couldntLoadThisList"),
                text: errors[MailStore.error] || qsTrId("mail.listPane.gmailAnsweredWithAnError"),
                action: qsTrId("mail.listPane.tryAgain"),
                warn: true,
                run: () => MailStore.refresh()
            };
        if (q !== "")
            return {
                glyph: G.magnify,
                title: qsTrId("mail.listPane.noMessagesMatch"),
                text: qsTrId("mail.listPane.tryOtherWordsOrGmails"),
                run: () => {}
            };
        return {
            glyph: G.inbox,
            title: qsTrId("mail.listPane.nothingIn").arg(head.title),
            text: qsTrId("mail.listPane.newMailShowsHereAs"),
            run: () => {}
        };
    }
}
